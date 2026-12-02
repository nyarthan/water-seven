import test from "node:test";
import assert from "node:assert/strict";
import { mkdtemp, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { discoverAndLoadExtensions } from "@earendil-works/pi-coding-agent";

async function loadQuestionTool(t) {
  const directory = await mkdtemp(join(tmpdir(), "pi-question-test-"));
  t.after(() => rm(directory, { recursive: true, force: true }));
  const path = fileURLToPath(new URL("./ask-user-question.ts", import.meta.url));
  const loaded = await discoverAndLoadExtensions([path], directory, directory);
  assert.deepEqual(loaded.errors, []);
  return loaded.extensions[0].tools.get("ask_user_question").definition;
}

for (const count of [1, 2]) {
  test(`reports a ${count}-question dialog as blocked until it closes`, async (t) => {
    const tool = await loadQuestionTool(t);
    const questions = Array.from({ length: count }, () => ({ question: "Continue?" }));
    const opened = Promise.withResolvers();
    const dialog = Promise.withResolvers();
    const execution = tool.execute("question-test", { questions }, undefined, undefined, {
      mode: "tui",
      ui: {
        custom(_factory, options) {
          opened.resolve(options);
          return dialog.promise;
        },
      },
    });

    const options = await opened.promise;
    // Close even if the assertion fails, so a failed test leaves no pending tool.
    dialog.resolve({ _tag: "Cancelled", answers: [] });
    const result = await execution;
    assert.deepEqual(options?.blocked, {
      kind: "question",
      message: "Waiting for your answers",
    });
    assert.equal(result.details.cancelled, true);
  });
}

test("a single confirmation choice distinguishes selection from a free-text edit", async (t) => {
  const tool = await loadQuestionTool(t);
  const params = {
    questions: [
      {
        header: "Review scope",
        question: "Confirm this scope, or type what you want to change.",
        options: [{ label: "Confirm" }],
      },
    ],
  };
  const submit = (inputs) =>
    tool.execute("review-confirmation", params, undefined, undefined, {
      mode: "tui",
      ui: {
        custom(factory) {
          return new Promise((resolve) => {
            const dialog = factory({ requestRender() {} }, {}, {}, resolve);
            for (const input of inputs) dialog.handleInput(input);
          });
        },
      },
    });

  const confirmed = await submit(["\r"]);
  assert.equal(confirmed.details.cancelled, false);
  assert.equal(confirmed.details.answers[0].answer, "Confirm");
  assert.equal(confirmed.details.answers[0].suggestionIndex, 1);

  const edited = await submit(["\x1b[B", "\r", ..."Exclude generated files", "\r"]);
  assert.equal(edited.details.cancelled, false);
  assert.equal(edited.details.answers[0].answer, "Exclude generated files");
  assert.equal(edited.details.answers[0].suggestionIndex, undefined);
});

test("non-TUI execution does not open a blocking dialog", async (t) => {
  const tool = await loadQuestionTool(t);
  const result = await tool.execute(
    "question-test",
    { questions: [{ question: "Continue?" }] },
    undefined,
    undefined,
    {
      mode: "rpc",
      ui: { custom: () => assert.fail("must not open a TUI dialog") },
    },
  );
  assert.equal(result.details.cancelled, true);
});
