import type { Provider } from "@earendil-works/pi-ai";
import { openaiCodexProvider } from "@earendil-works/pi-ai/providers/openai-codex";
import {
  codexProviderForAccount,
  type CodexAccount,
  withCodexFastMode,
  withCurrentCodexModels,
} from "./codex-account-routing.js";

export * from "./codex-account-routing.js";

interface CodexProviderOptions {
  readonly isFastMode?: () => boolean;
}

export function createCodexProvider(
  account: CodexAccount,
  options: CodexProviderOptions = {},
): Provider<"openai-codex-responses"> {
  const provider = openaiCodexProvider();
  const id = codexProviderForAccount(account);
  const models = withCurrentCodexModels(provider.getModels()).map((model) => ({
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
