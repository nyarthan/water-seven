import { homedir } from "node:os";
import { isAbsolute, join, relative, resolve } from "node:path";
import type { OpenAICodexResponsesOptions } from "@earendil-works/pi-ai";

export const PERSONAL_CODEX_PROVIDER = "openai-codex";
export const WORK_CODEX_PROVIDER = "openai-codex-work";
export const DEFAULT_CODEX_MODEL = "gpt-6.3-astra";

export type CodexAccount = "personal" | "work";

export const SELECTED_CODEX_MODEL_IDS = ["gpt-6.3-astra", "gpt-6.2-sol", "gpt-6.1-terra"] as const;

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
