import test from "node:test";
import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { once } from "node:events";
import { mkdtemp, mkdir, readFile, rm, writeFile } from "node:fs/promises";
import { createServer } from "node:http";
import { createServer as createSocketServer } from "node:net";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { setTimeout as delay } from "node:timers/promises";
import { pathToFileURL } from "node:url";

async function listen(server) {
  server.listen(0, "127.0.0.1");
  await once(server, "listening");
  return server.address().port;
}

async function close(server) {
  await new Promise((resolve, reject) =>
    server.close((error) => (error ? reject(error) : resolve())),
  );
}

async function stop(child) {
  if (!child || child.exitCode !== null || child.signalCode !== null) return;
  const exited = once(child, "exit");
  child.kill("SIGTERM");
  await Promise.race([exited, delay(3000, undefined, { ref: false })]);
  if (child.exitCode === null && child.signalCode === null) child.kill("SIGKILL");
  await exited;
}

test(
  "deployed web MCP configuration works in codemode without browser access or paid tools",
  { timeout: 45_000 },
  async () => {
    const configured = JSON.parse(
      await readFile(process.env.PI_TEST_MCP_CONFIG, "utf8"),
    ).mcpServers;
    const root = await mkdtemp(join(tmpdir(), "water-seven-pi-web-test-"));
    const cwd = join(root, "project");
    const agentDir = join(root, "agent");
    const environment = {
      HOME: root,
      XDG_CONFIG_HOME: join(root, ".config"),
      XDG_DATA_HOME: join(root, ".local", "share"),
      XDG_STATE_HOME: join(root, ".local", "state"),
      XDG_CACHE_HOME: join(root, ".cache"),
      PI_CODING_AGENT_DIR: agentDir,
    };
    const previousEnvironment = Object.fromEntries(
      Object.keys(environment).map((key) => [key, process.env[key]]),
    );
    Object.assign(process.env, environment);
    const calls = [];
    const inputSchema = { type: "object", properties: {} };
    // TinyFish is a loopback fixture: neither searches nor page URLs leave this process.
    const http = createServer(async (request, response) => {
      if (request.url !== "/mcp") {
        response.writeHead(503).end(); // Keep Browse's optional update check local too.
        return;
      }
      if (request.method !== "POST") {
        response.writeHead(request.method === "DELETE" ? 200 : 405).end();
        return;
      }
      let body = "";
      for await (const chunk of request) body += chunk;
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
          result = {
            tools: [
              "search",
              "fetch_content",
              "run_web_automation",
              "top_up_wallet",
              "future_paid_tool",
            ].map((name) => ({ name, description: name, inputSchema })),
          };
          break;
        case "tools/call":
          calls.push(message.params);
          result = {
            content: [{ type: "text", text: `${message.params.name}-fixture` }],
          };
          break;
        default:
          response
            .writeHead(200, { "Content-Type": "application/json" })
            .end(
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
    let relay;
    let session;
    try {
      await mkdir(cwd);
      await mkdir(agentDir);
      const fixtureUrl = `http://127.0.0.1:${await listen(http)}`;
      const reservation = createSocketServer();
      const port = await listen(reservation);
      await close(reservation);
      const relayEnv = {
        ...environment,
        PATH: process.env.PATH,
        OPENCODE_BROWSER_PORT: String(port),
        OPENCODE_BROWSER_RELEASE_SERVICE: `${fixtureUrl}/updates`,
        // Deliberately conflicting values: the Nix wrapper must override them.
        OPENCODE_BROWSER_TOOLS: "execute",
        OPENCODE_BROWSER_AUTO_UPDATE: "on",
      };
      // Foreground relay on a private test port: never pair or contact a real browser.
      relay = spawn(configured.browse.command, ["serve"], {
        cwd,
        env: relayEnv,
        stdio: ["ignore", "ignore", "pipe"],
      });
      let relayErrors = "";
      relay.stderr.on("data", (data) => {
        relayErrors = (relayErrors + data).slice(-4096);
      });
      let ready = false;
      for (let attempt = 0; attempt < 100; attempt++) {
        assert.equal(relay.exitCode, null, relayErrors);
        try {
          const response = await fetch(`http://127.0.0.1:${port}/version`);
          await response.body?.cancel();
          ready = true;
          break;
        } catch {
          await delay(50);
        }
      }
      assert.ok(ready, `Browse relay did not start: ${relayErrors}`);
      await writeFile(
        join(agentDir, "mcp.json"),
        JSON.stringify({
          mcpServers: {
            browse: { ...configured.browse, env: relayEnv },
            tinyfish: { ...configured.tinyfish, url: `${fixtureUrl}/mcp` },
          },
        }),
      );

      // Use the deployed Pi SDK and its own AI dependency, not checkout node_modules.
      const sdkUrl = pathToFileURL(process.env.PI_TEST_SDK_MODULE);
      const sdk = await import(sdkUrl.href);
      const { fauxProvider, fauxAssistantMessage, fauxToolCall } = await import(
        new URL("../node_modules/@earendil-works/pi-ai/dist/index.js", sdkUrl).href
      );
      const faux = fauxProvider({
        provider: "water-seven-web-test",
        models: [{ id: "local" }],
        tokensPerSecond: 100_000,
      });
      const script = (code) =>
        fauxAssistantMessage(fauxToolCall("codemode", { code }), { stopReason: "toolUse" });
      faux.setResponses([
        () =>
          script(`
const tinyfish = ALL_TOOLS.filter(t => t.name.startsWith("mcp__tinyfish__")).map(t => t.name).sort();
if (JSON.stringify(tinyfish) !== JSON.stringify(["mcp__tinyfish__fetch_content", "mcp__tinyfish__search"]))
  throw new Error("Unexpected TinyFish tools: " + tinyfish.join(","));
const browse = ALL_TOOLS.filter(t => t.name.startsWith("mcp__browse__")).map(t => t.name);
for (const name of ["navigate", "snapshot", "screenshot", "handoff"])
  if (!browse.includes("mcp__browse__" + name)) throw new Error("Missing plain Browse tool: " + name);
if (browse.includes("mcp__browse__execute")) throw new Error("Browse is exposing its nested execute tool");
return await Promise.all([
  tools.mcp__tinyfish__search({ query: "fixture query" }),
  tools.mcp__tinyfish__fetch_content({ urls: ["https://example.com/"] })
]);`),
        () => script("return await tools.mcp__browse__status({});"),
        () =>
          script(`
const failures = [];
for (const name of ["run_web_automation", "top_up_wallet", "future_paid_tool"]) {
  try {
    await tools["mcp__tinyfish__" + name]({});
    throw new Error("Hidden tool was reachable: " + name);
  } catch (error) {
    failures.push(String(error.message));
  }
}
return failures;`),
        () => fauxAssistantMessage("Done."),
      ]);
      const settingsManager = sdk.SettingsManager.inMemory({ defaultTools: ["+codemode"] });
      const resourceLoader = new sdk.DefaultResourceLoader({
        cwd,
        agentDir,
        settingsManager,
        noExtensions: true,
        noSkills: true,
        noPromptTemplates: true,
        noThemes: true,
        noContextFiles: true,
        extensionFactories: [
          sdk.createCodemodeExtension({ models: false }),
          sdk.createMcpExtension(),
          (pi) => pi.registerProvider(faux.provider),
        ],
      });
      await resourceLoader.reload();
      assert.deepEqual(resourceLoader.getExtensions().errors, []);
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
        model: faux.getModel("local"),
        sessionManager: sdk.SessionManager.inMemory(cwd),
        noTools: "builtin",
      }));
      await session.bindExtensions({});
      await session.prompt("Check only the isolated web tool fixtures.");
      const results = session.messages.filter(
        (m) => m.role === "toolResult" && m.toolName === "codemode",
      );
      assert.equal(results.length, 3);
      for (const result of results) assert.ok(!result.isError, JSON.stringify(result.content));
      const text = (result) => result.content.map((block) => block.text ?? "").join("\n");
      assert.match(text(results[0]), /search-fixture/);
      assert.match(text(results[0]), /fetch_content-fixture/);
      assert.match(text(results[1]), /off/);
      assert.doesNotMatch(text(results[2]), /Hidden tool was reachable/);
      assert.equal((text(results[2]).match(/does not exist/g) ?? []).length, 3);
      assert.deepEqual(calls.map((call) => call.name).sort(), ["fetch_content", "search"]);
      assert.deepEqual(calls.find((call) => call.name === "search").arguments, {
        query: "fixture query",
      });
      assert.deepEqual(calls.find((call) => call.name === "fetch_content").arguments, {
        urls: ["https://example.com/"],
      });
    } finally {
      try {
        if (session) {
          try {
            await session.extensionRunner.emit({ type: "session_shutdown", reason: "quit" });
          } finally {
            session.dispose();
          }
        }
      } finally {
        try {
          await stop(relay);
          if (http.listening) await close(http);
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
