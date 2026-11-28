"""Exercise bootstrap dispatch and safety gates without touching a machine."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

BOOTSTRAP = sys.argv.pop()
MOCK = r"""#!/usr/bin/env python3
import json
import os
from pathlib import Path
import sys

command = Path(sys.argv[0]).name
args = sys.argv[1:]
with open(os.environ["MOCK_LOG"], "a") as log:
    log.write(json.dumps([command, *args]) + "\n")
if any("--flake" == arg or "#" in arg for arg in args):
    sys.exit("flake interface reached")
if command == "git":
    if args == ["rev-parse", "--show-toplevel"]:
        print(os.environ["MOCK_REPOSITORY"])
    elif "status" in args:
        print(" M changed" if os.environ.get("MOCK_DIRTY") else "", end="")
    elif "branch" in args:
        print("main")
    elif "rev-parse" in args:
        print("0123456789abcdef0123456789abcdef01234567")
    elif "remote" in args:
        print("https://example.invalid/water-seven.git")
    else:
        sys.exit("unexpected git operation")
elif command == "nix":
    assert args[0] == "eval" and "--file" in args and "--argstr" in args
    if any("followUpSteps" in arg for arg in args):
        print("Test follow-up")
    else:
        print("/dev/fixture")
elif command == "nix-build":
    assert "--argstr" in args and "-A" in args
    if os.environ.get("MOCK_BUILD_FAIL"):
        sys.exit(71)
    attr = args[args.index("-A") + 1]
    print("/nix/store/fixture-disko" if attr.endswith("diskoScript") else "/nix/store/fixture-system")
elif command == "ssh":
    if "--bytes" in args:
        print(32 * 1024 ** 3)
elif command == "nixos-anywhere":
    sys.exit(73)  # Stop before checkout transfer, password changes, or reboot.
elif command == "uname":
    print(os.environ["MOCK_PLATFORM"])
elif command == "id":
    print("jannis" if "-un" in args else "1000")
elif command == "fdesetup":
    print("FileVault is Off" if os.environ.get("MOCK_FILEVAULT_OFF") else "FileVault is On")
elif command == "scutil":
    print("mini-sunny")
elif command == "dscl":
    print("UserShell: /run/current-system/sw/bin/bash")
elif command == "sudo":
    pass  # Record activation commands; never execute them.
else:
    sys.exit("unexpected command")
"""


class BootstrapTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.home = self.root / "home"
        self.repository = self.home / "Projects/water-seven"
        self.repository.mkdir(parents=True)
        self.bin = self.root / "bin"
        self.bin.mkdir()
        mock = self.bin / "mock"
        mock.write_text(MOCK.replace("#!/usr/bin/env python3", f"#!{sys.executable}", 1))
        mock.chmod(0o755)
        for name in ("git", "nix", "nix-build", "ssh", "nixos-anywhere",
                     "uname", "id", "fdesetup", "scutil", "dscl", "sudo"):
            (self.bin / name).symlink_to(mock)
        self.log = self.root / "commands.jsonl"
        self.env = dict(os.environ, HOME=str(self.home), TMPDIR=str(self.root),
                        PATH=f"{self.bin}:{os.environ['PATH']}",
                        MOCK_REPOSITORY=str(self.repository), MOCK_LOG=str(self.log),
                        MOCK_PLATFORM="Linux",
                        WATER_SEVEN_DEPLOYMENT_READY_HOSTS="baratie mini-merry mini-sunny striker")

    def run_bootstrap(self, *args, input=""):
        return subprocess.run(["bash", BOOTSTRAP, *args], env=self.env,
                              input=input, text=True, capture_output=True)

    def commands(self, name):
        if not self.log.exists():
            return []
        return [args for command, *args in map(json.loads, self.log.read_text().splitlines())
                if command == name]

    def test_help_and_unknown_host(self):
        self.assertEqual(self.run_bootstrap("--help").returncode, 0)
        self.assertNotEqual(self.run_bootstrap("unknown").returncode, 0)
        self.assertFalse(self.log.exists())

    def test_unreviewed_host(self):
        self.env["WATER_SEVEN_DEPLOYMENT_READY_HOSTS"] = ""
        self.assertIn("not marked deployment-ready",
                      self.run_bootstrap("mini-merry").stderr)
        self.assertFalse(self.log.exists())

    def test_dirty_checkout(self):
        self.env["MOCK_DIRTY"] = "1"
        self.assertIn("clean Git worktree",
                      self.run_bootstrap("mini-merry").stderr)
        self.assertFalse(self.commands("nix-build"))

    def test_remote_build_failure_precedes_authorization(self):
        self.env["MOCK_BUILD_FAIL"] = "1"
        result = self.run_bootstrap("mini-merry", "--target", "root@fixture")
        self.assertEqual(result.returncode, 71, result.stderr)
        self.assertNotIn("This will erase", result.stdout)
        self.assertFalse(self.commands("nixos-anywhere"))

    def test_remote_rejects_wrong_confirmation(self):
        result = self.run_bootstrap("mini-merry", "--target", "root@fixture",
                                    input="wrong-host\n")
        self.assertIn("erasure was not authorized", result.stderr)
        self.assertFalse(self.commands("nixos-anywhere"))

    def test_remote_rejects_mismatched_passphrases(self):
        result = self.run_bootstrap("mini-merry", "--target", "root@fixture",
                                    input="mini-merry\nfixture-one\nfixture-two\n")
        self.assertIn("passphrases did not match", result.stderr)
        self.assertFalse(self.commands("nixos-anywhere"))
        self.assertFalse(list(self.root.glob("water-seven-luks.*")))

    def test_remote_uses_prebuilt_revision_stamped_closures(self):
        result = self.run_bootstrap("mini-merry", "--target", "root@fixture",
                                    input="mini-merry\nfixture\nfixture\n")
        self.assertEqual(result.returncode, 73, result.stderr)
        install, = self.commands("nixos-anywhere")
        self.assertIn("--store-paths", install)
        self.assertIn("/nix/store/fixture-disko", install)
        self.assertIn("/nix/store/fixture-system", install)
        self.assertIn("--disk-encryption-keys", install)
        builds = self.commands("nix-build")
        self.assertEqual(len(builds), 2)
        for args in builds:
            self.assertIn("revision", args)
            self.assertIn("0123456789abcdef0123456789abcdef01234567", args)
        self.assertFalse(list(self.root.glob("water-seven-luks.*")))

    def test_local_install_requires_root(self):
        result = self.run_bootstrap("mini-merry")
        self.assertIn("must run as root", result.stderr)
        self.assertFalse(self.commands("nix-build"))

    def test_darwin_requires_filevault(self):
        self.env.update(MOCK_PLATFORM="Darwin", MOCK_FILEVAULT_OFF="1")
        result = self.run_bootstrap("mini-sunny")
        self.assertIn("enable FileVault", result.stderr)
        self.assertFalse(self.commands("sudo"))
        self.assertFalse(self.commands("nix-build"))

    def test_darwin_sets_generation_then_activates_without_rebuilding(self):
        self.env["MOCK_PLATFORM"] = "Darwin"
        result = self.run_bootstrap("mini-sunny")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(len(self.commands("nix-build")), 1)
        profile, activation = self.commands("sudo")
        self.assertEqual(profile[:4], ["nix-env", "-p",
                                     "/nix/var/nix/profiles/system", "--set"])
        self.assertEqual(activation[-1], "activate")
        self.assertTrue(activation[0].endswith("/sw/bin/darwin-rebuild"))
        self.assertIn("Test follow-up", result.stdout)


unittest.main()
