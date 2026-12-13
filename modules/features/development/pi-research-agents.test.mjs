import test from "node:test";
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { once } from "node:events";
import { mkdir, mkdtemp, readFile, rm, symlink, writeFile } from "node:fs/promises";
import { createServer } from "node:http";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { setTimeout as delay } from "node:timers/promises";
import { fileURLToPath, pathToFileURL } from "node:url";

// Real background child sessions, but all model and MCP traffic stays on this loopback fixture.
test(
  "managed research and review agents use their scoped tools in real background children",
  { timeout: 90_000 },
  async () => {
    const root = await mkdtemp(join(tmpdir(), "water-seven-research-agents-"));
    const cwd = join(root, "project");
    const agentDir = join(root, "agent");
    const sdkUrl = pathToFileURL(process.env.PI_TEST_SDK_MODULE);
    const environment = {
      HOME: root,
      TMPDIR: join(root, "tmp"),
      XDG_CONFIG_HOME: join(root, ".config"),
      XDG_DATA_HOME: join(root, ".local", "share"),
      XDG_STATE_HOME: join(root, ".local", "state"),
      XDG_CACHE_HOME: join(root, ".cache"),
      PI_CODING_AGENT_DIR: agentDir,
      PI_OFFLINE: "1",
      // This test embeds the deployed SDK instead of starting through Pi's CLI entrypoint.
      PI_SUBAGENTS_PI_CODING_AGENT_PACKAGE_ROOT: fileURLToPath(new URL("../", sdkUrl)),
    };
    const previousEnvironment = Object.fromEntries(
      Object.keys(environment).map((key) => [key, process.env[key]]),
    );
    Object.assign(process.env, environment);
    const researchRoles = ["researcher", "evidence-auditor"];
    const reviewRole = "reviewer";
    const roles = [...researchRoles, reviewRole];
    let reviewBase;
    let reviewHead;
    const requests = new Map(roles.map((role) => [role, []]));
    const calls = [];
    const launches = new Map();
    const completed = new Set();
    let session;
    let context;
    let subagentTool;
    let waitForParentMcp;
    const http = createServer(async (request, response) => {
      let body = "";
      for await (const chunk of request) body += chunk;
      if (request.url === "/v1/chat/completions") {
        const input = JSON.parse(body);
        if (!requests.has(input.model)) {
          response.writeHead(400).end();
          return;
        }
        requests.get(input.model).push(input);
        const toolResults = input.messages.filter((message) => message.role === "tool");
        const isReview = input.model === reviewRole;
        const needsTool = toolResults.length < 2;
        const reviewUsesCodemode = isReview && toolResults.length === 1;
        const toolName = isReview
          ? reviewUsesCodemode
            ? "codemode"
            : "bash"
          : toolResults.length === 0
            ? "mcp__tinyfish__search"
            : "mcp__tinyfish__fetch_content";
        const delta = needsTool
          ? {
              role: "assistant",
              tool_calls: [
                {
                  index: 0,
                  id: `fixture-${toolResults.length}`,
                  type: "function",
                  function: {
                    name: toolName,
                    arguments: JSON.stringify(
                      isReview
                        ? reviewUsesCodemode
                          ? {
                              code: [
                                'text("REVIEW_TOOLS=" + ALL_TOOLS.map(tool => tool.name).sort().join(","));',
                                `const result = await tools.bash({command: ${JSON.stringify(`git diff --no-ext-diff --no-textconv ${reviewBase} ${reviewHead} -- review.txt`)}});`,
                                'if (result.exit_code !== 0 || result.truncated) throw new Error("Missing fixture diff");',
                                'text(result.output.split("\\n").filter(line => /^[-+]review-fixture/.test(line)).join("\\n"));',
                              ].join("\n"),
                            }
                          : { command: `git diff --name-status ${reviewBase} ${reviewHead} --` }
                        : toolResults.length === 0
                          ? { query: `${input.model} fixture` }
                          : { urls: ["https://example.com/evidence"] },
                    ),
                  },
                },
              ],
            }
          : {
              role: "assistant",
              content: isReview
                ? "No candidates in the fixture."
                : "Fixture research complete. The fetched source supports the fixture claim.",
            };
        response.writeHead(200, { "Content-Type": "text/event-stream" });
        const chunk = {
          id: "fixture-completion",
          object: "chat.completion.chunk",
          created: 0,
          model: input.model,
        };
        response.write(
          `data: ${JSON.stringify({ ...chunk, choices: [{ index: 0, delta, finish_reason: null }] })}\n\n`,
        );
        response.write(
          `data: ${JSON.stringify({ ...chunk, choices: [{ index: 0, delta: {}, finish_reason: needsTool ? "tool_calls" : "stop" }], usage: { prompt_tokens: 100, completion_tokens: 20, total_tokens: 120 } })}\n\n`,
        );
        response.end("data: [DONE]\n\n");
        return;
      }
      if (request.url !== "/mcp") {
        response.writeHead(404).end();
        return;
      }
      if (request.method !== "POST") {
        response.writeHead(request.method === "DELETE" ? 200 : 405).end();
        return;
      }
      const message = JSON.parse(body);
      if (message.id === undefined) {
        response.writeHead(202).end();
        return;
      }
      let result;
      switch (message.method) {
        case "initialize":
          result = {
            protocolVersion: message.params.protocolVersion,
            capabilities: { tools: {} },
            serverInfo: { name: "tinyfish-fixture", version: "1" },
          };
          break;
        case "tools/list":
          // Leave a connection pending so the child must wait before checking its tool allowlist.
          await delay(100);
          result = {
            tools: [
              {
                name: "search",
                description: "Find sources",
                inputSchema: {
                  type: "object",
                  properties: { query: { type: "string" } },
                  required: ["query"],
                },
              },
              {
                name: "fetch_content",
                description: "Read sources",
                inputSchema: {
                  type: "object",
                  properties: { urls: { type: "array", items: { type: "string" } } },
                  required: ["urls"],
                },
              },
              {
                name: "top_up_wallet",
                description: "Not allowed",
                inputSchema: { type: "object", properties: {} },
              },
            ],
          };
          break;
        case "tools/call":
          calls.push(message.params);
          result = {
            content: [
              {
                type: "text",
                text:
                  message.params.name === "search"
                    ? JSON.stringify({
                        results: [
                          {
                            title: "Fixture source",
                            url: "https://example.com/evidence",
                            snippet: "The fixture claim is supported.",
                          },
                        ],
                      })
                    : "# Fixture source\nThe fixture claim is supported.",
              },
            ],
          };
          break;
        default:
          response.writeHead(200, { "Content-Type": "application/json" }).end(
            JSON.stringify({
              jsonrpc: "2.0",
              id: message.id,
              error: { code: -32601, message: "Unknown method" },
            }),
          );
          return;
      }
      response
        .writeHead(200, { "Content-Type": "application/json" })
        .end(JSON.stringify({ jsonrpc: "2.0", id: message.id, result }));
    });
    try {
      await mkdir(cwd);
      await mkdir(agentDir);
      await mkdir(environment.TMPDIR);
      await symlink(process.env.PI_TEST_AGENTS_DIR, join(agentDir, "agents"), "dir");
      const managedSettings = JSON.parse(await readFile(process.env.PI_TEST_SETTINGS, "utf8"));
      await writeFile(
        join(agentDir, "settings.json"),
        JSON.stringify({ subagents: managedSettings.subagents }),
      );
      await writeFile(
        join(agentDir, "AGENTS.md"),
        "WATER_SEVEN_GLOBAL_POLICY_FIXTURE: follow the shared authorization policy.\n",
      );
      await writeFile(
        join(cwd, "AGENTS.md"),
        "WATER_SEVEN_PROJECT_POLICY_FIXTURE: follow this repository's rules.\n",
      );
      const git = (...args) => execFileSync("git", args, { cwd, encoding: "utf8" }).trim();
      git("init", "-q");
      await writeFile(join(cwd, "review.txt"), "review-fixture-before\n");
      await writeFile(join(cwd, "local-only.txt"), "original\n");
      git("add", "review.txt", "local-only.txt");
      git(
        "-c",
        "user.name=Review Fixture",
        "-c",
        "user.email=review@example.invalid",
        "commit",
        "-qm",
        "base",
      );
      reviewBase = git("rev-parse", "HEAD");
      await writeFile(join(cwd, "review.txt"), "review-fixture-after\n");
      git(
        "-c",
        "user.name=Review Fixture",
        "-c",
        "user.email=review@example.invalid",
        "commit",
        "-qam",
        "head",
      );
      reviewHead = git("rev-parse", "HEAD");
      await writeFile(join(cwd, "review.txt"), "review-fixture-local-edit\n");
      await writeFile(join(cwd, "local-only.txt"), "dirty checkout\n");
      http.listen(0, "127.0.0.1");
      await once(http, "listening");
      const endpoint = `http://127.0.0.1:${http.address().port}`;
      const configured = JSON.parse(await readFile(process.env.PI_TEST_MCP_CONFIG, "utf8"))
        .mcpServers.tinyfish;
      await writeFile(
        join(agentDir, "mcp.json"),
        JSON.stringify({ mcpServers: { tinyfish: { ...configured, url: `${endpoint}/mcp` } } }),
      );
      await writeFile(
        join(agentDir, "models.json"),
        JSON.stringify({
          providers: {
            "fixture-web": {
              baseUrl: `${endpoint}/v1`,
              api: "openai-completions",
              apiKey: "synthetic-test-key-not-a-credential",
              models: roles.map((id) => ({
                id,
                name: id,
                reasoning: false,
                input: ["text"],
                contextWindow: 32000,
                maxTokens: 2000,
                cost: { input: 0, output: 0, cacheRead: 0, cacheWrite: 0 },
              })),
            },
          },
        }),
      );
      const sdk = await import(sdkUrl.href);
      const { fauxProvider, fauxAssistantMessage, fauxToolCall } = await import(
        new URL("../node_modules/@earendil-works/pi-ai/dist/index.js", sdkUrl).href
      );
      const faux = fauxProvider({
        provider: "water-seven-research-test",
        models: [{ id: "parent" }],
        tokensPerSecond: 100_000,
      });
      const call = (args) =>
        fauxAssistantMessage(fauxToolCall("subagent", { args }), { stopReason: "toolUse" });
      faux.setResponses([
        () => call({ action: "guide" }),
        ...roles.flatMap((role) => [
          () =>
            call({
              agent: role,
              task:
                role === reviewRole
                  ? `Inspect this exact comparison: ${reviewBase} to ${reviewHead}. Trusted guidance: WATER_SEVEN_GLOBAL_POLICY_FIXTURE forbids edits.`
                  : `Inspect public fixture evidence as ${role}.`,
              async: true,
              model: `fixture-web/${role}:off`,
              options: { context: "fresh", mission: false, timeoutMs: 20000 },
            }),
          () => {
            assert.ok(launches.has(role), `Missing launch receipt for ${role}`);
            return call({
              action: "wait",
              id: launches.get(role),
              options: { timeoutMs: 30000, stopOnAttention: false },
            });
          },
        ]),
        () => fauxAssistantMessage("Done."),
      ]);
      const settingsManager = sdk.SettingsManager.inMemory({});
      const resourceLoader = new sdk.DefaultResourceLoader({
        cwd,
        agentDir,
        settingsManager,
        noExtensions: true,
        noSkills: true,
        noPromptTemplates: true,
        noThemes: true,
        noContextFiles: true,
        additionalExtensionPaths: ["builtin:mcp", process.env.PI_TEST_SUBAGENTS_EXTENSION],
        extensionFactories: [
          { name: "mcp", builtin: true, factory: sdk.createMcpExtension() },
          (pi) => {
            pi.registerProvider(faux.provider);
            waitForParentMcp = () =>
              pi.getPendingNamespaces().find(({ namespace }) => namespace.name === "mcp__tinyfish")
                ?.ready;
            pi.on("session_start", (_event, ctx) => {
              context = ctx;
            });
            pi.on("tool_result", (event) => {
              if (event.toolName !== "subagent") return;
              const args = event.input.args ?? event.input;
              if (args.agent && event.details?.asyncId)
                launches.set(args.agent, event.details.asyncId);
              for (const result of event.details?.completions ?? [])
                if (result.success) completed.add(result.runId);
            });
          },
        ],
      });
      await resourceLoader.reload();
      assert.deepEqual(resourceLoader.getExtensions().errors, []);
      subagentTool = resourceLoader
        .getExtensions()
        .extensions.map((extension) => extension.tools.get("subagent")?.definition)
        .find(Boolean);
      const modelRuntime = await sdk.ModelRuntime.create({
        authPath: join(agentDir, "auth.json"),
        modelsPath: join(agentDir, "models.json"),
        allowModelNetwork: false,
      });
      ({ session } = await sdk.createAgentSession({
        cwd,
        agentDir,
        settingsManager,
        resourceLoader,
        modelRuntime,
        model: faux.getModel("parent"),
        sessionManager: sdk.SessionManager.inMemory(cwd),
        noTools: "builtin",
      }));
      await session.bindExtensions({});
      // Isolate child startup: the parent resolves selectors against its already-discovered tools.
      await waitForParentMcp();
      await session.prompt(
        "Verify managed research and review profiles against local fixtures only.",
      );
      const results = session.messages.filter(
        (message) => message.role === "toolResult" && message.toolName === "subagent",
      );
      for (const result of results) assert.ok(!result.isError, JSON.stringify(result.content));
      assert.equal(
        results.length,
        1 + roles.length * 2,
        JSON.stringify(results.map((result) => result.content)),
      );
      assert.equal(launches.size, roles.length);
      assert.equal(completed.size, roles.length);
      const reviewTurns = requests.get(reviewRole);
      assert.equal(
        reviewTurns.length,
        3,
        "review agent should enumerate paths, inspect the pinned diff, and give a final answer",
      );
      const reviewTools = reviewTurns[0].tools.map((tool) => tool.function.name).sort();
      assert.deepEqual(reviewTools, [
        "bash",
        "codemode",
        "contact_supervisor",
        "find",
        "grep",
        "ls",
        "read",
      ]);
      assert.match(JSON.stringify(reviewTurns[0].messages), /WATER_SEVEN_GLOBAL_POLICY_FIXTURE/);
      assert.doesNotMatch(
        JSON.stringify(reviewTurns[0].messages),
        /WATER_SEVEN_PROJECT_POLICY_FIXTURE/,
      );
      const [inventory, evidence] = reviewTurns[2].messages
        .filter((message) => message.role === "tool")
        .map((message) => message.content);
      assert.match(inventory, /M\s+review\.txt/);
      assert.doesNotMatch(inventory, /local-only\.txt/);
      assert.match(evidence, /Script completed/);
      const reachable = evidence.match(/^REVIEW_TOOLS=([^\n]+)$/m)?.[1]?.split(",");
      assert.ok(reachable?.includes("bash"));
      assert.deepEqual(
        reachable.filter((name) => !reviewTools.includes(name)),
        [],
      );
      assert.match(evidence, /-review-fixture-before/);
      assert.match(evidence, /\+review-fixture-after/);
      assert.doesNotMatch(evidence, /review-fixture-local-edit/);
      assert.equal(await readFile(join(cwd, "review.txt"), "utf8"), "review-fixture-local-edit\n");
      assert.equal(await readFile(join(cwd, "local-only.txt"), "utf8"), "dirty checkout\n");
      for (const role of researchRoles) {
        const turns = requests.get(role);
        assert.equal(turns.length, 3, `${role}: search, fetch, final answer`);
        const prompt = JSON.stringify(turns[0].messages);
        assert.match(prompt, /WATER_SEVEN_GLOBAL_POLICY_FIXTURE/);
        assert.match(prompt, /WATER_SEVEN_PROJECT_POLICY_FIXTURE/);
        const toolNames = turns[0].tools.map((tool) => tool.function.name);
        assert.deepEqual(toolNames.filter((name) => name.startsWith("mcp__")).sort(), [
          "mcp__tinyfish__fetch_content",
          "mcp__tinyfish__search",
        ]);
        assert.ok(toolNames.includes("read"));
        assert.ok(!toolNames.includes("bash"));
        assert.equal(toolNames.includes("write"), role === "researcher");
        assert.doesNotMatch(toolNames.join(","), /web_search|get_search_content|source_check/);
      }
      assert.equal(calls.filter((call) => call.name === "search").length, 2);
      assert.equal(calls.filter((call) => call.name === "fetch_content").length, 2);
      assert.ok(calls.every((call) => ["search", "fetch_content"].includes(call.name)));
    } finally {
      try {
        if (subagentTool && context) {
          for (const id of launches.values()) {
            if (!completed.has(id))
              await subagentTool.execute(
                `cleanup-${id}`,
                { args: { action: "stop", id } },
                undefined,
                undefined,
                context,
              );
          }
        }
        if (session) {
          try {
            await session.extensionRunner.emit({ type: "session_shutdown", reason: "quit" });
          } finally {
            session.dispose();
          }
        }
      } finally {
        try {
          if (http.listening) await new Promise((resolve) => http.close(resolve));
        } finally {
          for (const [key, value] of Object.entries(previousEnvironment)) {
            if (value === undefined) delete process.env[key];
            else process.env[key] = value;
          }
          await rm(root, { recursive: true, force: true });
        }
      }
    }
  },
);
