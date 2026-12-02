import type { Provider } from "@earendil-works/pi-ai";
import { builtinProviders } from "@earendil-works/pi-ai/providers/all";
import {
  codexProviderForAccount,
  type CodexAccount,
  PERSONAL_CODEX_PROVIDER,
  withCodexFastMode,
} from "./codex-account-routing.js";

export * from "./codex-account-routing.js";

interface CodexProviderOptions {
  readonly isFastMode?: () => boolean;
}

export function createCodexProvider(
  account: CodexAccount,
  options: CodexProviderOptions = {},
): Provider<"openai-codex-responses"> {
  // Pi 1.7 exposes providers/all to both CLI and SDK extensions. The unbundled
  // SDK loader misresolves the individual openai-codex provider subpath.
  const provider = builtinProviders().find(
    (candidate): candidate is Provider<"openai-codex-responses"> =>
      candidate.id === PERSONAL_CODEX_PROVIDER &&
      candidate.getModels().every(({ api }) => api === "openai-codex-responses"),
  );
  if (!provider) throw new Error("Pi's bundled OpenAI Codex Responses provider is missing.");
  const id = codexProviderForAccount(account);
  const models = provider.getModels().map((model) => ({
    ...model,
    provider: id,
  }));

  return {
    ...provider,
    id,
    name: `OpenAI Codex (${account === "work" ? "Work" : "Personal"})`,
    getModels: () => models,
    stream: (model, context, streamOptions) => {
      const requestOptions = withCodexFastMode(
        streamOptions,
        options.isFastMode?.() ?? false,
      ) as typeof streamOptions;
      return provider.stream(model, context, requestOptions);
    },
  };
}
