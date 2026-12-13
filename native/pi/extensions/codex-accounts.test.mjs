import test from "node:test";
import assert from "node:assert/strict";
import { openaiCodexProvider } from "@earendil-works/pi-ai/providers/openai-codex";

import {
  codexAccountForCwd,
  codexAccountForProvider,
  codexProviderForAccount,
  DEFAULT_CODEX_MODEL,
  PERSONAL_CODEX_PROVIDER,
  SELECTED_CODEX_MODEL_IDS,
  withCodexFastMode,
  WORK_CODEX_PROVIDER,
} from "./shared/codex-account-routing.ts";

const home = "/Users/test";

test("bettermarks and its descendants use the work account", () => {
  assert.equal(codexAccountForCwd(`${home}/Projects/bettermarks`, home), "work");
  assert.equal(codexAccountForCwd(`${home}/Projects/bettermarks/product/repository`, home), "work");
});

test("similarly named and unrelated directories use the personal account", () => {
  assert.equal(codexAccountForCwd(`${home}/Projects/bettermarks-old`, home), "personal");
  assert.equal(codexAccountForCwd(`${home}/Projects/water-seven`, home), "personal");
});

test("account switching defaults to the balanced current model", () => {
  assert.equal(DEFAULT_CODEX_MODEL, "gpt-6.2-sol");
});

test("fast mode requests priority processing without changing standard requests", () => {
  const options = { serviceTier: "flex", sessionId: "session-1" };

  assert.equal(withCodexFastMode(options, false), options);
  assert.deepEqual(withCodexFastMode(options, true), {
    serviceTier: "priority",
    sessionId: "session-1",
  });
  assert.deepEqual(withCodexFastMode(undefined, true), { serviceTier: "priority" });
});

test("the Codex catalog exposes the selected models with valid Astra thinking levels", () => {
  assert.deepEqual(SELECTED_CODEX_MODEL_IDS, ["gpt-6.3-astra", "gpt-6.2-sol", "gpt-6.1-terra"]);
  const models = openaiCodexProvider().getModels();

  for (const modelId of SELECTED_CODEX_MODEL_IDS) {
    assert.equal(models.filter((model) => model.id === modelId).length, 1, modelId);
  }
  const astra = models.find(({ id }) => id === "gpt-6.3-astra");
  assert.equal(astra.thinkingLevelMap.off, null);
  assert.equal(astra.thinkingLevelMap.minimal, "low");
});

test("account provider mappings round trip", () => {
  assert.equal(codexProviderForAccount("personal"), PERSONAL_CODEX_PROVIDER);
  assert.equal(codexProviderForAccount("work"), WORK_CODEX_PROVIDER);
  assert.equal(codexAccountForProvider(PERSONAL_CODEX_PROVIDER), "personal");
  assert.equal(codexAccountForProvider(WORK_CODEX_PROVIDER), "work");
  assert.equal(codexAccountForProvider("anthropic"), undefined);
});
