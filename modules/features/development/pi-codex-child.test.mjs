import test from "node:test";
import assert from "node:assert/strict";
import { mkdir, mkdtemp, rm, symlink } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

test("detached Pi startup resolves the real work Codex provider without credentials", async () => {
  const root = await mkdtemp(join(tmpdir(), "water-seven-codex-child-"));
  const cwd = join(root, "Projects", "bettermarks", "project");
  const agentDir = join(root, ".pi", "agent");
  const sdkUrl = pathToFileURL(process.env.PI_TEST_SDK_MODULE);
  const environment = {
    HOME: root,
    XDG_CONFIG_HOME: join(root, ".config"),
    XDG_DATA_HOME: join(root, ".local", "share"),
    XDG_STATE_HOME: join(root, ".local", "state"),
    XDG_CACHE_HOME: join(root, ".cache"),
    PI_CODING_AGENT_DIR: agentDir,
    PI_OFFLINE: "1",
    PI_SUBAGENTS_PI_CODING_AGENT_PACKAGE_ROOT: fileURLToPath(new URL("../", sdkUrl)),
  };
  const previous = Object.fromEntries(
    Object.keys(environment).map((key) => [key, process.env[key]]),
  );
  Object.assign(process.env, environment);
  let factory;
  try {
    await mkdir(cwd, { recursive: true });
    const extensions = join(agentDir, "extensions");
    await mkdir(extensions, { recursive: true });
    await symlink(process.env.PI_TEST_CODEX_EXTENSION, join(extensions, "codex-accounts.ts"));
    // Use the unbundled host SDK path that detached runners import, not Pi's CLI bundle.
    const { createJiti } = await import(new URL("../node_modules/jiti/lib/jiti.mjs", sdkUrl).href);
    const jiti = createJiti(import.meta.url, { fsCache: false, tryNative: false });
    const { createDefaultChildSessionFactory } = await jiti.import(
      process.env.PI_TEST_SUBAGENT_CHILD_SESSION,
    );
    factory = createDefaultChildSessionFactory();
    const model = "openai-codex-work/gpt-6.3-astra";
    const child = await factory.create({
      cwd,
      projectTrusted: false,
      ambientExtensions: true,
      extensionPaths: [],
      hooks: [],
      storage: { kind: "memory" },
      model,
      tools: ["read"],
      runtime: {},
      noSkills: true,
      noContextFiles: true,
    });
    assert.equal(child.modelId, model);
    assert.equal(child.claimedProvider, "openai-codex-work");
    // Startup only: no prompt, OAuth, or model request.
  } finally {
    try {
      await factory?.dispose();
    } finally {
      for (const [key, value] of Object.entries(previous)) {
        if (value === undefined) delete process.env[key];
        else process.env[key] = value;
      }
      await rm(root, { recursive: true, force: true });
    }
  }
});
