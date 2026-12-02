import test from "node:test";
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { mkdir, mkdtemp, readFile, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { discoverAndLoadExtensions } from "@earendil-works/pi-coding-agent";

test("review agent reads the requested Git comparison, not the current checkout", async (t) => {
  const cwd = await mkdtemp(join(tmpdir(), "water-seven-review-git-"));
  t.after(() => rm(cwd, { recursive: true, force: true }));
  const git = (...args) =>
    execFileSync("git", args, {
      cwd,
      encoding: "utf8",
      env: { ...process.env, GIT_CONFIG_NOSYSTEM: "1", GIT_CONFIG_GLOBAL: "/dev/null" },
      stdio: ["ignore", "pipe", "pipe"],
    }).trim();
  const put = (path, text) => writeFile(join(cwd, path), text);
  git("init", "-q");
  git("config", "user.name", "Review Fixture");
  git("config", "user.email", "review@example.invalid");
  git("config", "commit.gpgsign", "false");
  git("config", "core.hooksPath", "/dev/null");
  const file = "literal[1].txt";
  await put(file, "original\n");
  await put("literal1.txt", "neighbor original\n");
  await put("long.txt", Array.from({ length: 240 }, (_, i) => `source ${i + 1}\n`).join(""));
  git("add", ".");
  git("commit", "-qm", "base");
  const base = git("rev-parse", "HEAD");
  await put(file, "committed\n");
  await put("literal1.txt", "neighbor changed\n");
  git("commit", "-qam", "change");
  const head = git("rev-parse", "HEAD");
  await put(file, "staged\n");
  git("add", "--", file);
  await put(file, "working\n");
  const before = git("status", "--porcelain");

  const extension = fileURLToPath(new URL("../agents/tools/review-git.ts", import.meta.url));
  const loaded = await discoverAndLoadExtensions([extension], cwd, cwd);
  assert.deepEqual(loaded.errors, []);
  assert.deepEqual([...loaded.extensions[0].tools.keys()], ["review_git"]);
  const tool = loaded.extensions[0].tools.get("review_git").definition;
  const query = (params) =>
    tool.execute("fixture", { path: file, ...params }, undefined, undefined, { cwd });
  const text = async (params) => (await query(params)).content[0].text;

  const committed = await text({ mode: "committed", base, head });
  assert.match(committed, /-original\n\+committed/);
  assert.doesNotMatch(committed, /working|staged|neighbor/);
  assert.match(await text({ mode: "staged", base: head }), /-committed\n\+staged/);
  assert.match(await text({ mode: "unstaged" }), /-staged\n\+working/);
  assert.match(await text({ mode: "tracked", base: head }), /-committed\n\+working/);
  assert.equal(await text({ mode: "commit-file", head }), "committed\n");
  assert.equal(await text({ mode: "index-file" }), "staged\n");
  const page = await query({ mode: "commit-file", path: "long.txt", head });
  assert.equal(page.details.nextOffset, 161);
  assert.match(
    await text({ mode: "commit-file", path: "long.txt", head, offset: 161 }),
    /^source 161\n/,
  );

  await assert.rejects(query({ mode: "committed", base: "HEAD", head }), /full commit ID/);
  await assert.rejects(query({ mode: "committed", base, head: "f".repeat(40) }), /Git read failed/);
  await assert.rejects(
    query({ mode: "commit-file", path: "../outside", head }),
    /literal repository-relative/,
  );
  assert.equal(git("status", "--porcelain"), before);
  assert.equal(git("rev-parse", "HEAD"), head);
  assert.equal(await readFile(join(cwd, file), "utf8"), "working\n");

  await mkdir(join(cwd, "directory"));
  await assert.rejects(query({ mode: "unstaged", path: "directory" }), /single file/);
  git("config", "filter.fixture.clean", "touch filter-ran; cat");
  await put(".gitattributes", "*.txt filter=fixture\n");
  await assert.rejects(query({ mode: "unstaged" }), /Git filter attribute/);
  await assert.rejects(readFile(join(cwd, "filter-ran")), { code: "ENOENT" });
  assert.equal(await text({ mode: "commit-file", head }), "committed\n");
});
