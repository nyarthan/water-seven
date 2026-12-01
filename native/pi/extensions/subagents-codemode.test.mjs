import test from "node:test";
import assert from "node:assert/strict";
import { mkdtemp, mkdir, rm } from "node:fs/promises";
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

// Exercise the real packaged extension and codemode, without model requests or child launches.
test(
  "subagents are callable from codemode without the old activation tool",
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
      await mkdir(agentDir);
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
          script('return await tools.subagent({ action: "list", options: { search: "worker" } });'),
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
            pi.on("session_start", () => pi.setActiveTools([...pi.getActiveTools(), "codemode"]));
          },
        ],
      });
      await resourceLoader.reload();
      assert.deepEqual(resourceLoader.getExtensions().errors, []);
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
      assert.equal(results.length, 3);
      for (const result of results) assert.ok(!result.isError, JSON.stringify(result.content));
      const text = (result) => result.content.map((block) => block.text ?? "").join("\n");
      assert.match(text(results[0]), /subagent guide/);
      assert.match(text(results[1]), /worker/);
      assert.match(text(results[2]), /wait.*cannot run from a codemode script/);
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
