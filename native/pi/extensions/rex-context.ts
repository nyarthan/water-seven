import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

/** Adapt Rex's SessionStart hook to Pi's extension lifecycle. */
export default function rexContext(pi: ExtensionAPI) {
  let context: string | undefined;

  pi.on("session_start", async (_event, ctx) => {
    context = undefined;
    if (!process.env["REX_BLOCK"]?.trim()) return;

    try {
      const result = await pi.exec(
        "rex",
        [
          "--autostart=false",
          "__internal",
          "session-start",
          "--agent",
          "pi",
          "--feature-session-naming=false",
        ],
        { cwd: ctx.cwd, timeout: 5000, maxBuffer: 64 * 1024 },
      );
      if (result.code === 0 && !result.killed && !result.truncated) {
        context = result.stdout.trim() || undefined;
      }
    } catch {
      // Like Rex's command hooks, this optional integration must not prevent startup.
    }
  });

  pi.on("before_agent_start", (event) => {
    // Replace the section instead of appending persistent messages on every run.
    if (context) event.systemPromptOptions.sections["rex_context"] = context;
    else delete event.systemPromptOptions.sections["rex_context"];
  });

  pi.on("session_shutdown", () => {
    context = undefined;
  });
}
