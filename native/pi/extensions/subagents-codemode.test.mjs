import test from "node:test";
import assert from "node:assert/strict";
import { copyFile, cp, mkdtemp, mkdir, readFile, readdir, rm, writeFile } from "node:fs/promises";
import { createHash } from "node:crypto";
import { execFileSync } from "node:child_process";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import {
  fauxAssistantMessage,
  fauxProvider,
  fauxToolCall,
  getCurrentTools,
} from "@earendil-works/pi-ai";
import {
  createAgentSession,
  createCodemodeExtension,
  DefaultResourceLoader,
  ModelRuntime,
  SessionManager,
  SettingsManager,
} from "@earendil-works/pi-coding-agent";

const agentDirectory = new URL("../agents/", import.meta.url);

test("vendored agents account for every pinned builtin and retain upstream provenance", async () => {
  const sources = JSON.parse(await readFile(new URL("SOURCES.json", agentDirectory), "utf8"));
  const upstreamDirectory = new URL("./agents/", import.meta.resolve("pi-subagents"));
  const markdownFiles = async (directory) =>
    (await readdir(directory)).filter((name) => name.endsWith(".md")).sort();
  const names = await markdownFiles(upstreamDirectory);
  assert.deepEqual(await markdownFiles(agentDirectory), names);
  assert.deepEqual(Object.keys(sources.files).sort(), names);
  const manifest = JSON.parse(await readFile(new URL("../package.json", import.meta.url), "utf8"));
  assert.equal(
    manifest.dependencies["pi-subagents"],
    `github:nicobailon/pi-subagents#${sources.revision}`,
  );
  for (const name of names) {
    const upstream = await readFile(new URL(name, upstreamDirectory), "utf8");
    const local = await readFile(new URL(name, agentDirectory), "utf8");
    assert.equal(
      createHash("sha256").update(upstream).digest("hex"),
      sources.files[name].sha256,
      name,
    );
    if (!sources.files[name].modified) assert.equal(local, upstream, name);
    else if (sources.files[name].formattingOnly) {
      const formatted = execFileSync("oxfmt", ["--stdin-filepath", name], {
        input: upstream,
        encoding: "utf8",
      });
      assert.equal(local, formatted, name);
    } else if (name === "reviewer.md") {
      assert.match(local, /^name: reviewer$/m);
      assert.match(local, /^tools: review_git, read, grep, find, ls, contact_supervisor$/m);
      assert.match(local, /^subagentOnlyExtensions: \.\/tools\/review-git\.ts$/m);
      assert.doesNotMatch(local, /watchdog_diff/);
    } else {
      assert.ok(["researcher.md", "evidence-auditor.md"].includes(name));
      assert.doesNotMatch(local, /web_search|get_search_content|source_check|pi-web-access/);
      assert.match(local, /mcp:tinyfish\/search, mcp:tinyfish\/fetch_content/);
      assert.match(local, /^async: true$/m);
    }
  }
  assert.equal(
    await readFile(new URL("LICENSE", agentDirectory), "utf8"),
    await readFile(new URL("./LICENSE", import.meta.resolve("pi-subagents")), "utf8"),
  );
});

// Exercise the real packaged extension and codemode, without model requests or child launches.
test(
  "subagents keep the guide and catalog free of archived skills and honor managed defaults",
  { timeout: 30_000 },
  async () => {
    const root = await mkdtemp(join(tmpdir(), "pi-subagents-codemode-test-"));
    const cwd = join(root, "project");
    const agentDir = join(root, "agent");
    const environment = {
      HOME: root,
      XDG_CONFIG_HOME: join(root, ".config"),
      XDG_STATE_HOME: join(root, ".state"),
      PI_CODING_AGENT_DIR: agentDir,
    };
    const previousEnvironment = Object.fromEntries(
      Object.keys(environment).map((key) => [key, process.env[key]]),
    );
    Object.assign(process.env, environment);
    let session;
    try {
      await mkdir(cwd);
      await mkdir(join(agentDir, "extensions", "subagent"), { recursive: true });
      await copyFile(
        new URL("./subagent/config.json", import.meta.url),
        join(agentDir, "extensions", "subagent", "config.json"),
      );
      await cp(agentDirectory, join(agentDir, "agents"), { recursive: true });
      for (const name of ["workmux", "coordinator", "worktree", "playwright-skill"]) {
        const directory = join(root, ".agents", "skills-bkp", name);
        await mkdir(directory, { recursive: true });
        await writeFile(
          join(directory, "SKILL.md"),
          `---\nname: ${name}\ndescription: Archived skill, not an available agent\ndisable-model-invocation: true\n---\nArchived instructions.\n`,
        );
      }
      await writeFile(
        join(root, ".agents", "local-agent.md"),
        "---\nname: local-agent\ndescription: Intentional user agent outside the backup\n---\nAnswer the assigned question.\n",
      );
      const managedSettings = JSON.parse(
        await readFile(new URL("../settings.json", import.meta.url), "utf8"),
      );
      await writeFile(
        join(agentDir, "settings.json"),
        JSON.stringify({ subagents: managedSettings.subagents }),
      );
      let capabilities;
      let guide;
      const faux = fauxProvider({
        provider: "water-seven-subagents-test",
        models: [{ id: "local" }],
        tokensPerSecond: 100_000,
      });
      const script = (code) =>
        fauxAssistantMessage(fauxToolCall("codemode", { code }), { stopReason: "toolUse" });
      faux.setResponses([
        (context) => {
          const declared = getCurrentTools(context.messages).map((tool) => tool.name);
          assert.ok(declared.includes("subagent"));
          assert.ok(!declared.includes("subagents_enable"));
          return script('return await tools.subagent({ action: "guide" });');
        },
        () =>
          script(
            'return await tools.subagent({ action: "list", options: { capabilities: true } });',
          ),
        ...["researcher", "evidence-auditor", "worker", "advisor"].map(
          (agent) => () =>
            script(
              `return await tools.subagent({ action: "get", agent: ${JSON.stringify(agent)} });`,
            ),
        ),
        () =>
          script(`try {
  await tools.subagent({ action: "wait", all: true });
  throw new Error("blocking wait unexpectedly succeeded");
} catch (error) {
  return String(error.message);
}`),
        () => fauxAssistantMessage("Done."),
      ]);
      const settingsManager = SettingsManager.inMemory({});
      const resourceLoader = new DefaultResourceLoader({
        cwd,
        agentDir,
        settingsManager,
        noExtensions: true,
        noSkills: true,
        noPromptTemplates: true,
        noThemes: true,
        noContextFiles: true,
        additionalExtensionPaths: [fileURLToPath(import.meta.resolve("pi-subagents"))],
        extensionFactories: [
          createCodemodeExtension({ models: false }),
          (pi) => {
            pi.registerProvider(faux.provider);
            pi.on("tool_result", (event) => {
              if (event.toolName !== "subagent") return;
              if (event.details?.agentCapabilities) capabilities = event.details.agentCapabilities;
              if (event.details?.guide) guide = event.details.guide;
            });
            pi.on("session_start", () => pi.setActiveTools([...pi.getActiveTools(), "codemode"]));
          },
        ],
      });
      await resourceLoader.reload();
      const extensions = resourceLoader.getExtensions();
      assert.deepEqual(extensions.errors, []);
      const subagentTool = extensions.extensions
        .map((extension) => extension.tools.get("subagent")?.definition)
        .find(Boolean);
      assert.equal(typeof subagentTool?.renderResult, "function");
      const summary = subagentTool
        .renderResult(
          {
            content: [{ type: "text", text: "First result line\nSecond result line" }],
            details: {
              mode: "single",
              results: [{ index: 0, agent: "worker", task: "Fixture", exitCode: 0 }],
            },
          },
          { expanded: true, isPartial: false },
          { fg: (_color, text) => text, bold: (text) => text },
          { state: {}, isError: false },
        )
        .render(100);
      assert.equal(summary.length, 1, "summary must stay one row even when expanded");
      assert.match(summary[0], /worker.*completed/);
      const modelRuntime = await ModelRuntime.create({
        authPath: join(agentDir, "auth.json"),
        modelsPath: join(agentDir, "models.json"),
        allowModelNetwork: false,
      });
      ({ session } = await createAgentSession({
        cwd,
        agentDir,
        settingsManager,
        resourceLoader,
        modelRuntime,
        model: faux.getModel("local"),
        sessionManager: SessionManager.inMemory(cwd),
        noTools: "builtin",
      }));
      await session.bindExtensions({});
      await session.prompt("Inspect subagent support; do not launch children.");
      const results = session.messages.filter(
        (message) => message.role === "toolResult" && message.toolName === "codemode",
      );
      assert.equal(results.length, 7);
      for (const result of results) assert.ok(!result.isError, JSON.stringify(result.content));
      const text = (result) => result.content.map((block) => block.text ?? "").join("\n");
      assert.match(text(results[0]), /subagent guide/);
      const names = [
        ...(await readdir(agentDirectory))
          .filter((name) => name.endsWith(".md"))
          .map((name) => name.slice(0, -3)),
        "local-agent",
      ].sort();
      assert.deepEqual(
        guide.agents.slice().sort(),
        names.filter((name) => !name.endsWith("-writer")),
      );
      assert.deepEqual(capabilities.agents.map((agent) => agent.name).sort(), names);
      assert.ok(capabilities.agents.every((agent) => agent.source === "user"));
      for (const name of ["researcher", "evidence-auditor"]) {
        const agent = capabilities.agents.find((entry) => entry.name === name);
        assert.deepEqual(agent.tools.mcpDirectTools, ["tinyfish/search", "tinyfish/fetch_content"]);
        assert.equal(agent.execution.defaultAsync, true);
        assert.equal(agent.tools.ambient, false);
        assert.ok(!agent.tools.names.includes("bash"));
        assert.ok(!agent.tools.names.includes("write") || name === "researcher");
      }
      for (const result of results.slice(2, 6)) {
        assert.match(text(result), /Inherit project context: true/);
        assert.match(text(result), /Inherit global context: true/);
      }
      assert.ok(text(results[5]).includes("Agent: oracle (user)"));
      assert.match(text(results[6]), /wait.*cannot run from a codemode script/);
    } finally {
      if (session) {
        await session.extensionRunner.emit({ type: "session_shutdown", reason: "quit" });
        session.dispose();
      }
      for (const [key, value] of Object.entries(previousEnvironment)) {
        if (value === undefined) delete process.env[key];
        else process.env[key] = value;
      }
      await rm(root, { recursive: true, force: true });
    }
  },
);
