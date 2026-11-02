import { homedir } from "node:os";
import { isAbsolute, join, relative, resolve } from "node:path";
import type { Model, OpenAICodexResponsesOptions } from "@earendil-works/pi-ai";

export const PERSONAL_CODEX_PROVIDER = "openai-codex";
export const WORK_CODEX_PROVIDER = "openai-codex-work";
export const DEFAULT_CODEX_MODEL = "gpt-6.1-sol";

export type CodexAccount = "personal" | "work";

export const SELECTED_CODEX_MODEL_IDS = ["gpt-6-astra", "gpt-6.1-sol", "gpt-6.1-terra"] as const;

const GPT_6_1_TERRA: Model<"openai-codex-responses"> = {
  id: "gpt-6.1-terra",
  name: "GPT-6.1 Terra",
  api: "openai-codex-responses",
  provider: PERSONAL_CODEX_PROVIDER,
  baseUrl: "https://chatgpt.com/backend-api",
  reasoning: true,
  input: ["text", "image"],
  cost: {
    input: 1,
    output: 5,
    cacheRead: 0.05,
    cacheWrite: 1.25,
    tiers: [
      {
        inputTokensAbove: 272_000,
        input: 2,
        output: 7.5,
        cacheRead: 0.1,
        cacheWrite: 2.5,
      },
    ],
  },
  contextWindow: 500_000,
  maxTokens: 128_000,
  thinkingLevelMap: {
    off: "none",
    minimal: "low",
    low: "low",
    medium: "medium",
    high: "high",
    xhigh: "xhigh",
    max: "max",
  },
  compat: {
    supportsOpenAIGrammarTools: true,
    supportsAdditionalTools: true,
    supportsToolSearch: true,
    supportsMidConvoSystemMessages: true,
  },
  inputLimits: {
    images: {
      resize: {
        maxWidth: 2_000,
        maxHeight: 2_000,
        maxBytes: 4_718_592,
        jpegQuality: 80,
      },
    },
  },
  type: "chat",
};

// Native extension providers bypass Pi's remote catalog overlay. Add models
// published only in pi.dev until they reach pi-ai's bundled Codex catalog.
export function withCurrentCodexModels(
  bundledModels: readonly Model<"openai-codex-responses">[],
): Model<"openai-codex-responses">[] {
  return [
    ...bundledModels,
    ...(bundledModels.some((model) => model.id === GPT_6_1_TERRA.id) ? [] : [GPT_6_1_TERRA]),
  ];
}

export function withCodexFastMode(
  options: OpenAICodexResponsesOptions | undefined,
  enabled: boolean,
): OpenAICodexResponsesOptions | undefined {
  return enabled ? { ...options, serviceTier: "priority" } : options;
}

export function codexProviderForAccount(account: CodexAccount): string {
  return account === "work" ? WORK_CODEX_PROVIDER : PERSONAL_CODEX_PROVIDER;
}

export function codexAccountForProvider(provider: string): CodexAccount | undefined {
  if (provider === PERSONAL_CODEX_PROVIDER) return "personal";
  if (provider === WORK_CODEX_PROVIDER) return "work";
  return undefined;
}

export function codexAccountForCwd(cwd: string, home = homedir()): CodexAccount {
  const workRoot = resolve(join(home, "Projects", "bettermarks"));
  const pathFromWorkRoot = relative(workRoot, resolve(cwd));
  const isInsideWorkRoot =
    pathFromWorkRoot === "" ||
    (!pathFromWorkRoot.startsWith("..") && !isAbsolute(pathFromWorkRoot));
  return isInsideWorkRoot ? "work" : "personal";
}
