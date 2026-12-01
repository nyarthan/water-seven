import test from "node:test";
import assert from "node:assert/strict";
import rexContext from "./rex-context.ts";

function setBlock(t, block) {
  const previous = process.env.REX_BLOCK;
  if (block === undefined) delete process.env.REX_BLOCK;
  else process.env.REX_BLOCK = block;
  t.after(() => {
    if (previous === undefined) delete process.env.REX_BLOCK;
    else process.env.REX_BLOCK = previous;
  });
}

function harness(exec = async () => ({ code: 0, stdout: "Rex terminal context" })) {
  const handlers = new Map();
  const calls = [];
  rexContext({
    on: (event, handler) => handlers.set(event, handler),
    exec: async (...args) => {
      calls.push(args);
      return exec(...args);
    },
  });
  return {
    calls,
    start: () => handlers.get("session_start")({}, { cwd: "/project" }),
    shutdown: () => handlers.get("session_shutdown")(),
    sections(initial = {}) {
      const event = { systemPromptOptions: { sections: { ...initial } } };
      handlers.get("before_agent_start")(event);
      return event.systemPromptOptions.sections;
    },
  };
}

for (const block of [undefined, "", "  "]) {
  test(`outside Rex (${JSON.stringify(block)}), does not run the CLI or retain old context`, async (t) => {
    setBlock(t, block);
    const pi = harness();
    await pi.start();
    assert.deepEqual(pi.calls, []);
    assert.deepEqual(pi.sections({ rex_context: "Old pane", other: "Keep me" }), {
      other: "Keep me",
    });
  });
}

test("inside Rex, loads Pi-specific context once and preserves other prompt sections", async (t) => {
  setBlock(t, "block:test");
  const pi = harness(async () => ({ code: 0, stdout: "\nRex terminal context\n" }));
  assert.deepEqual(pi.calls, []);
  await pi.start();
  assert.deepEqual(pi.calls, [
    [
      "rex",
      [
        "--autostart=false",
        "__internal",
        "session-start",
        "--agent",
        "pi",
        "--feature-session-naming=false",
      ],
      { cwd: "/project", timeout: 5000, maxBuffer: 64 * 1024 },
    ],
  ]);
  const sections = pi.sections({ other: "Keep me" });
  assert.deepEqual(sections, { other: "Keep me", rex_context: "Rex terminal context" });
  assert.deepEqual(pi.sections(sections), sections);
  assert.equal(pi.calls.length, 1);
  pi.shutdown();
  assert.deepEqual(pi.sections(sections), { other: "Keep me" });
});

for (const result of [
  { code: 1, stdout: "Partial context" },
  { code: 0, stdout: "Partial context", killed: true },
  { code: 0, stdout: "Partial context", truncated: true },
  { code: 0, stdout: "  \n" },
]) {
  test(`ignores unsuccessful or empty hook output: ${JSON.stringify(result)}`, async (t) => {
    setBlock(t, "block:test");
    const pi = harness(async () => result);
    await pi.start();
    assert.deepEqual(pi.sections(), {});
  });
}

test("a missing or failing Rex command does not prevent startup", async (t) => {
  setBlock(t, "block:test");
  const pi = harness(async () => {
    throw new Error("spawn rex ENOENT");
  });
  await assert.doesNotReject(pi.start());
  assert.deepEqual(pi.sections(), {});
});

test("a new session outside Rex drops the preceding session's context", async (t) => {
  setBlock(t, "block:test");
  const pi = harness();
  await pi.start();
  const sections = pi.sections();
  assert.equal(sections.rex_context, "Rex terminal context");
  delete process.env.REX_BLOCK;
  await pi.start();
  assert.deepEqual(pi.sections(sections), {});
  assert.equal(pi.calls.length, 1);
});

test("a failed refresh drops the preceding session's context", async (t) => {
  setBlock(t, "block:test");
  let available = true;
  const pi = harness(async () => ({
    code: available ? 0 : 1,
    stdout: "Rex terminal context",
  }));
  await pi.start();
  const sections = pi.sections();
  available = false;
  await pi.start();
  assert.deepEqual(pi.sections(sections), {});
});
