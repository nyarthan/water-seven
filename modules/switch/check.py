"""Run the switch script with disposable Git checkouts and fake system commands."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

SCRIPT, CANDIDATE = sys.argv[1:]
del sys.argv[1:]
MOCK = r"""
import json
import os
from pathlib import Path
import sys

env = os.environ
root = Path(env["HOME"])
command = Path(sys.argv[0]).name
args = sys.argv[1:]
with (root / "log").open("a") as log:
    print(json.dumps([command, *args]), file=log)
darwin = env.get("DARWIN")
vm = env.get("VM")
new = env["CANDIDATE"]
if command == "uname":
    print({"-s": "Darwin" if darwin else "Linux", "-m": "arm64" if darwin else ("aarch64" if vm else "x86_64"),
           "-n": "mini-merry" if vm else "striker"}[args[0]])
elif command == "id":
    print("fixture")
elif command == "scutil":
    print("mini-sunny" if vm else "baratie")
elif command == "fdesetup":
    print("FileVault is Off" if env.get("NO_ENCRYPTION") else "FileVault is On")
elif command == "readlink":
    if args[-1] in ("/run/current-system", "/nix/var/nix/profiles/system"):
        key = "running" if args[-1].startswith("/run/") else "profile"
        print((root / key).read_text())
    else:
        print(Path(args[-1]).resolve(strict=True))
elif command == "nix":
    if args[0] == "eval":
        attr = args[args.index("revision") + 2]
        if attr.startswith("waterSeven.hosts."):
            expected = ("mini-sunny" if vm else "baratie") if darwin else ("mini-merry" if vm else "striker")
            assert attr == "waterSeven.hosts." + expected
            assert "deploymentReady" in args[-1]
            linux = "aarch64-linux" if vm else "x86_64-linux"
            print(env.get("TARGET", "aarch64-darwin" if darwin else linux))
        else:
            print({"waterSeven.username": "fixture", "waterSeven.projectsDirectory": "Code"}[attr])
    else:
        assert args[:2] == ["store", "diff-closures"]
        if env.get("FAIL_DIFF"):
            sys.exit(72)
elif command == "check.sh":
    source = Path(sys.argv[0]).parent.parent
    assert source != Path.cwd()
    assert not (source / "ignored").exists()
    assert (source / ".gitignore").read_text() == "ignored\n"
    if env.get("FAIL_CHECK"):
        sys.exit(70)
elif command == "nix-build":
    if env.get("FAIL_BUILD"):
        sys.exit(71)
    Path(args[args.index("--out-link") + 1]).symlink_to(new)
    if env.get("EDIT_DURING_BUILD"):
        Path("changed").touch()
elif command == "sudo":
    if args == ["-v"]:
        if env.get("EDIT_AFTER_CONFIRMATION"):
            Path("changed").touch()
        if env.get("CONCURRENT_SWITCH"):
            (root / "profile").write_text("another-generation")
    elif args[0] == "nix-env":
        assert args == ["nix-env", "-p", "/nix/var/nix/profiles/system", "--set", new]
        (root / "profile").write_text(new)
    else:
        if env.get("FAIL_ACTIVATION"):
            sys.exit(73)
        if not env.get("STALE"):
            (root / "running").write_text(new)
else:
    sys.exit("unexpected command")
"""


class SwitchTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name).resolve()
        self.repo = self.root / "Code/water-seven"
        (self.repo / "scripts").mkdir(parents=True)
        bin_dir = self.root / "bin"
        bin_dir.mkdir()
        mock = bin_dir / "mock"
        mock.write_text(f"#!{sys.executable}\n" + MOCK)
        mock.chmod(0o755)
        for command in ("id", "uname", "scutil", "fdesetup", "readlink", "nix",
                        "nix-build", "sudo"):
            (bin_dir / command).symlink_to(mock)
        (self.repo / "scripts/check.sh").symlink_to(mock)
        temp_link = self.root / "tmp-link"
        temp_link.symlink_to(self.root, target_is_directory=True)
        self.env = dict(HOME=str(self.root), TMPDIR=str(temp_link),
                        PATH=f"{bin_dir}:{os.environ['PATH']}", CANDIDATE=CANDIDATE,
                        WATER_SEVEN_ACCOUNT="fixture", WATER_SEVEN_PROJECTS="Code")
        for key in ("profile", "running"):
            (self.root / key).write_text("/nix/store/current")
        self.git("init", "--quiet", "-b", "main")
        (self.repo / ".gitignore").write_text("ignored\n")
        (self.repo / "ignored").touch()
        self.git("add", "scripts/check.sh", ".gitignore")
        self.git("-c", "user.name=Fixture", "-c", "user.email=test@example.invalid",
                 "commit", "--quiet", "-m", "fixture")
        self.revision = self.git("rev-parse", "HEAD")

    def git(self, *args):
        return subprocess.check_output(["git", *args], env=self.env, cwd=self.repo, text=True).strip()

    def switch(self, *args, answer="yes\n", **env):
        (self.root / "log").write_text("")
        return subprocess.run(["bash", SCRIPT, *args], env=self.env | env, cwd=self.repo,
                              input=answer, text=True, capture_output=True)

    def calls(self, name):
        lines = (self.root / "log").read_text().splitlines()
        return [args for cmd, *args in map(json.loads, lines) if cmd == name]

    def test_native_activation_uses_the_reviewed_build(self):
        for darwin in ("", "1"):
            with self.subTest(darwin=darwin):
                for key in ("profile", "running"):
                    (self.root / key).write_text("/nix/store/current")
                result = self.switch(DARWIN=darwin)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(self.calls("check.sh"), [[]])
                build, = self.calls("nix-build")
                self.assertIn("checks.host-baratie" if darwin else "checks.host-striker", build)
                self.assertIn(self.revision, build)
                self.assertNotEqual(build[0], str(self.repo))
                self.assertNotIn("tmp-link", Path(build[0]).parts)
                self.assertEqual(self.calls("nix")[0][3], build[0])
                self.assertFalse(Path(build[0]).exists())
                self.assertFalse(Path(build[build.index("--out-link") + 1]).is_symlink())
                self.assertIn(["store", "diff-closures", "/nix/store/current", CANDIDATE], self.calls("nix"))
                validate, profile, activate = self.calls("sudo")
                self.assertEqual(validate, ["-v"])
                self.assertEqual(profile[-2:], ["--set", CANDIDATE])
                if darwin:
                    self.assertEqual(activate, [CANDIDATE + "/sw/bin/darwin-rebuild", "activate"])
                else:
                    self.assertEqual(activate[0], "systemd-run")
                    self.assertEqual(activate[-2:], [CANDIDATE + "/bin/switch-to-configuration", "switch"])

    def test_branch_and_detached_head_need_explicit_opt_in(self):
        for args in (("switch", "-qc", "experiment"), ("checkout", "--quiet", "--detach")):
            self.git(*args)
            self.assertNotEqual(self.switch().returncode, 0)
            self.assertFalse(self.calls("nix-build"))
            branch = self.git("branch", "--show-current")
            result = self.switch("--allow-non-main", "--dry-run")
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertFalse(self.calls("sudo"))
            self.assertEqual(self.git("branch", "--show-current"), branch)
            self.assertEqual(self.git("rev-parse", "HEAD"), self.revision)

    def test_preview_cancel_and_failures_never_elevate(self):
        preview = self.switch("--dry-run")
        self.assertEqual(preview.returncode, 0, preview.stderr)
        self.assertFalse(self.calls("sudo"))
        for kwargs in ({"answer": "y\n"}, {"answer": ""}, {"FAIL_CHECK": "1"},
                       {"FAIL_BUILD": "1"}, {"FAIL_DIFF": "1"}, {"TARGET": "disabled"},
                       {"TARGET": "aarch64-linux"}, {"DARWIN": "1", "NO_ENCRYPTION": "1"},
                       {"WATER_SEVEN_PROJECTS": "Elsewhere"}, {"WATER_SEVEN_ACCOUNT": "root"}):
            with self.subTest(kwargs=kwargs):
                self.assertNotEqual(self.switch(**kwargs).returncode, 0)
                self.assertFalse(self.calls("sudo"))

    def test_no_remote_or_host_override(self):
        for arg in ("--target", "--rev", "striker"):
            self.assertNotEqual(self.switch(arg).returncode, 0)
            self.assertFalse(self.calls("nix-build"))
            self.assertFalse(self.calls("sudo"))

    def test_worktree_must_stay_clean(self):
        self.assertNotEqual(self.switch(EDIT_DURING_BUILD="1").returncode, 0)
        self.assertFalse(self.calls("sudo"))
        self.assertNotEqual(self.switch("--allow-non-main").returncode, 0)
        self.assertFalse(self.calls("check.sh"))

    def test_unchanged_generation_skips_activation(self):
        for key in ("profile", "running"):
            (self.root / key).write_text(CANDIDATE)
        result = self.switch(answer="")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertFalse(self.calls("sudo"))

    def test_vm_previews_select_local_hosts(self):
        for darwin, host in (("", "mini-merry"), ("1", "mini-sunny")):
            result = self.switch("--dry-run", VM="1", DARWIN=darwin)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertIn("checks.host-" + host, self.calls("nix-build")[0])
            self.assertFalse(self.calls("sudo"))

    def test_checkout_drift_during_sudo_stops_before_setting_generation(self):
        self.assertNotEqual(self.switch(EDIT_AFTER_CONFIRMATION="1").returncode, 0)
        self.assertEqual(self.calls("sudo"), [["-v"]])

    def test_profile_drift_stops_before_setting_generation(self):
        self.assertNotEqual(self.switch(CONCURRENT_SWITCH="1").returncode, 0)
        self.assertEqual(self.calls("sudo"), [["-v"]])

    def test_activation_failure_and_stale_system_are_reported(self):
        for key in ("FAIL_ACTIVATION", "STALE"):
            (self.root / "profile").write_text("/nix/store/current")
            result = self.switch(**{key: "1"})
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("activation", result.stderr)


unittest.main()
