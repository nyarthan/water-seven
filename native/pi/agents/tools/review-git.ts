import { execFile } from "node:child_process";
import { lstat } from "node:fs/promises";
import { join } from "node:path";
import { promisify } from "node:util";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { Schema } from "effect";

const Input = Schema.Struct({
  mode: Schema.Literals([
    "committed",
    "staged",
    "unstaged",
    "tracked",
    "commit-file",
    "index-file",
  ]).annotate({
    description:
      "committed: base to head; staged: base to index; unstaged: index to working tree; tracked: base to working tree; commit-file: file at head; index-file: file in index.",
  }),
  path: Schema.NonEmptyString.annotate({
    description: "Exact path relative to repository root, not a glob.",
  }),
  base: Schema.optionalKey(
    Schema.String.annotate({
      description: "Full diff base commit ID for committed, staged, or tracked.",
    }),
  ),
  head: Schema.optionalKey(
    Schema.String.annotate({ description: "Full head commit ID for committed or commit-file." }),
  ),
  offset: Schema.optionalKey(
    Schema.Int.check(Schema.isGreaterThanOrEqualTo(1)).annotate({
      description: "Start at this 1-based output line.",
    }),
  ),
});
interface ToolParameters {
  readonly "~unsafe": Schema.Schema.Type<typeof Input>;
}
const parameters = Schema.toJsonSchemaDocument(Input).schema as unknown as ToolParameters;
const decodeInput = Schema.decodeUnknownSync(Input);

const exec = promisify(execFile);
const OID = /^(?:[0-9a-f]{40}|[0-9a-f]{64})$/;
const PAGE_LINES = 160;
const PAGE_CHARS = 12_000;

async function git(cwd: string, args: string[], signal?: AbortSignal): Promise<string> {
  // Use real repository objects and the actual index, not ambient Git overrides.
  const env = Object.fromEntries(
    Object.entries(process.env).filter(([key]) => !key.startsWith("GIT_")),
  );
  try {
    const { stdout } = await exec(
      "git",
      [
        "--no-pager",
        "--no-replace-objects",
        "--literal-pathspecs",
        "-c",
        "core.fsmonitor=false",
        ...args,
      ],
      {
        cwd,
        signal,
        env: { ...env, GIT_OPTIONAL_LOCKS: "0", GIT_NO_LAZY_FETCH: "1", GIT_TERMINAL_PROMPT: "0" },
        encoding: "utf8",
        maxBuffer: 4 * 1024 * 1024,
        timeout: 10_000,
      },
    );
    return stdout;
  } catch (error) {
    const failure = error as { code?: string | number; signal?: string; stderr?: string };
    if (failure.code === "ERR_CHILD_PROCESS_STDIO_MAXBUFFER")
      throw new Error("Git output exceeds the read limit.");
    if (signal?.aborted || failure.signal) throw new Error("Git read cancelled or timed out.");
    throw new Error(
      `Git read failed: ${failure.stderr?.trim().slice(0, 1000) || failure.code || "unknown error"}`,
    );
  }
}

async function commit(cwd: string, value: string | undefined, signal?: AbortSignal) {
  if (!value || !OID.test(value))
    throw new Error("Supply the exact full commit ID from the handoff.");
  const resolved = await git(
    cwd,
    ["rev-parse", "--verify", "--end-of-options", `${value}^{commit}`],
    signal,
  );
  if (resolved.trim() !== value)
    throw new Error("The requested commit could not be resolved exactly.");
  return value;
}

function page(text: string, offset: number) {
  if (text.includes("\0")) throw new Error("Binary content is not available as a text page.");
  const lines = text === "" ? [] : text.replace(/\n$/, "").split("\n");
  let body = "";
  let line = offset - 1;
  for (; line < lines.length && line < offset - 1 + PAGE_LINES; line++) {
    const value = lines[line]!;
    if (body && body.length + value.length + 1 > PAGE_CHARS) break;
    body +=
      value.length > PAGE_CHARS ? `${value.slice(0, PAGE_CHARS)} [line clipped]\n` : `${value}\n`;
  }
  const nextOffset = line < lines.length ? line + 1 : undefined;
  return {
    content: [
      {
        type: "text" as const,
        text: `${body || "(no lines in this range)"}${nextOffset ? `\n[More lines: offset ${nextOffset}]` : ""}`,
      },
    ],
    details: { nextOffset },
  };
}

export default function reviewGit(pi: ExtensionAPI) {
  pi.registerTool({
    name: "review_git",
    label: "Review Git",
    description:
      "Read one literal repo-relative path in the confirmed Git comparison or a file at an exact commit/index. Read-only and local; does not fetch. Output is paged by line (up to 160 lines or 12,000 characters, long lines clipped).",
    parameters,
    async execute(_id, input, signal, _update, ctx) {
      const { mode, path, base, head, offset = 1 } = decodeInput(input);
      if (
        path.includes("\0") ||
        path.split("/").some((part) => part === "" || part === "." || part === "..")
      ) {
        throw new Error("Supply a literal repository-relative file path.");
      }
      const cwd = (await git(ctx.cwd, ["rev-parse", "--show-toplevel"], signal)).replace(/\n$/, "");
      if (mode === "commit-file" || mode === "index-file") {
        const revision = mode === "commit-file" ? await commit(cwd, head, signal) : "";
        return page(await git(cwd, ["cat-file", "blob", `${revision}:${path}`], signal), offset);
      }
      const comparison =
        mode === "committed"
          ? [await commit(cwd, base, signal), await commit(cwd, head, signal)]
          : mode === "staged"
            ? ["--cached", await commit(cwd, base, signal)]
            : mode === "tracked"
              ? [await commit(cwd, base, signal)]
              : [];
      if (mode === "unstaged" || mode === "tracked") {
        const info = await lstat(join(cwd, path)).catch((error: NodeJS.ErrnoException) => {
          if (error.code !== "ENOENT" && error.code !== "ENOTDIR") throw error;
          return undefined;
        });
        if (info?.isDirectory()) throw new Error("Specify a single file, not a directory.");
        // Unlike textconv, a clean/process filter can run even with --no-ext-diff.
        const attrs = await git(cwd, ["check-attr", "-z", "filter", "--", path], signal);
        const filter = attrs.split("\0")[2];
        if (filter !== "unspecified" && filter !== "unset") {
          throw new Error(
            "Working-tree diff unavailable for a path with a Git filter attribute; inspect authorized source directly and report the gap.",
          );
        }
      }
      return page(
        await git(
          cwd,
          [
            "diff",
            "--no-ext-diff",
            "--no-textconv",
            "--no-color",
            "--no-renames",
            "--ignore-submodules=dirty",
            "--submodule=short",
            ...comparison,
            "--",
            path,
          ],
          signal,
        ),
        offset,
      );
    },
  });
}
