"""Offline report delivery tests with temporary X25519 keys and a local fake gh."""
from pathlib import Path
import os
import shutil
import subprocess
import tempfile
import unittest

MARKETING = Path(__file__).resolve().parents[1]
CANARY = "private-report-canary"
GH = """#!/bin/bash
set -eu
if [[ "$1" == api ]]; then
  [[ "$2" == repos/demo/Example/actions/* ]] || exit 1
  printf '1234\\t2\\n'
else
  [[ "$*" == "run download 1234 -R demo/Example -n daily-report-1234-2 --dir "* ]] || exit 1
  cp "$RUNNER_TEMP/report.md.age" "${!#}/report.md.age"
fi
"""


@unittest.skipUnless(shutil.which("age") and shutil.which("age-keygen"), "requires age")
class DeliveryTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.checkout = self.root / "checkout"
        self.code = self.checkout / "marketing"
        self.code.mkdir(parents=True)
        self.runner = self.root / "runner"
        self.runner.mkdir()
        self.cipher = self.runner / "report.md.age"
        self.key = self.root / "temporary.agekey"
        self.env = {
            "PATH": str(self.root) + os.pathsep + os.environ["PATH"],
            "HOME": temp.name,
            "RUNNER_TEMP": str(self.runner),
            "GIT_CONFIG_NOSYSTEM": "1",
            "POSTHOG_QUERY_KEY": CANARY,
            "GITHUB_STEP_SUMMARY": str(self.runner / "summary"),
        }
        self.call("git", "init", "-q")
        self.call("git", "remote", "add", "origin", "git@github.com:demo/Example.git")
        # age 1.4 defaults to hybrid keys. Older tools default to X25519
        # and some do not recognize the -pq flag at all.
        usage = subprocess.run(["age-keygen", "--help"], env=self.env, text=True,
                               stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=10)
        flags = ["-pq=false"] if "-pq=false" in usage.stdout else []
        self.call("age-keygen", *flags, "-o", self.key)
        self.env["DAILY_REPORT_AGE_RECIPIENT"] = self.call("age-keygen", "-y", self.key).strip()
        for name in ("report.sh", "report-encrypt.sh"):
            shutil.copy(MARKETING / name, self.code)
        gh = self.root / "gh"
        gh.write_text(GH)
        gh.chmod(0o700)
        (self.code / "daily.py").write_text("""
import os, sys
from pathlib import Path
text = os.environ["POSTHOG_QUERY_KEY"]
print(text)
print(text, file=sys.stderr)
assert "GITHUB_STEP_SUMMARY" not in os.environ
Path(sys.argv[sys.argv.index("--output") + 1]).write_text(text)
if os.getenv("FAIL"):
    raise RuntimeError(text)
""")

    def call(self, *args, failure=False):
        result = subprocess.run(args, env=self.env, cwd=self.checkout, text=True,
                                capture_output=True, timeout=20)
        self.assertNotIn(CANARY, result.stdout + result.stderr)
        self.assertEqual(result.returncode != 0, failure, result.stderr)
        return result.stdout

    def test_private_round_trip(self):
        self.call("bash", "-x", "marketing/report-encrypt.sh")
        self.assertEqual(list(self.runner.iterdir()), [self.cipher])
        self.assertNotIn(CANARY.encode(), self.cipher.read_bytes())
        self.env["DAILY_REPORT_DIR"] = str(self.root / "Private Drive")
        path = self.call("bash", "marketing/report.sh", "--identity", self.key).strip()
        self.assertEqual(Path(path).name, "Example-daily-1234-2.md")
        self.assertEqual(Path(path).read_text(), CANARY)
        self.assertEqual(Path(path).stat().st_mode & 0o077, 0)
        dest = self.root / "selected.md"
        cmd = ["bash", "marketing/report.sh", "--identity", self.key, "--run", "1234", "--output"]
        self.call(*cmd, dest)
        self.assertEqual(dest.read_text(), CANARY)
        self.call(*cmd, self.checkout / "unsafe.md", failure=True)
        self.assertFalse((self.checkout / "unsafe.md").exists())
        dest.write_text("existing")
        self.call(*cmd, dest, failure=True)
        self.assertEqual(dest.read_text(), "existing")

    def test_tampering_does_not_publish_partial_plaintext(self):
        self.call("bash", "marketing/report-encrypt.sh")
        self.cipher.write_bytes(self.cipher.read_bytes()[:-1])
        dest = self.root / "protected.md"
        self.call("bash", "marketing/report.sh", "--identity", self.key, "--output", dest, failure=True)
        self.assertFalse(dest.exists())
        self.assertFalse(list(self.root.glob(".report.*")))

    def test_failure_does_not_log_or_retain_data(self):
        self.env["FAIL"] = "1"
        self.call("bash", "-x", "marketing/report-encrypt.sh", failure=True)
        self.assertEqual(list(self.runner.iterdir()), [])
        self.env["DAILY_REPORT_AGE_RECIPIENT"] = "age-plugin-other"
        self.call("bash", "marketing/report-encrypt.sh", failure=True)
        self.assertEqual(list(self.runner.iterdir()), [])
