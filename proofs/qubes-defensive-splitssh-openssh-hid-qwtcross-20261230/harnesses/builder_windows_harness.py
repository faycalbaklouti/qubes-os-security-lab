#!/usr/bin/env python3
"""Checks the changes to qubes-builder-windows with PowerShell 7 on Linux.

The functions of get-be.ps1 and prepare-be.ps1 are cut out of the real files
with the PowerShell parser and run in pwsh. The key checks use real gpg and
git with throwaway keys: A stands for the Qubes Master Signing Key, B for a
developer key that A certified, C for a key nobody certified, D for a key
nobody certified either, whose user ID contains the words TRUST_ULTIMATE. sign.bat and
wix.bat are checked as text, because there is no cmd.exe or signtool here;
nothing in this file ran them.

REPO_DIR  checkout of qubes-builder-windows
PWSH      PowerShell 7 executable (default: pwsh)
"""
import json
import os
import re
import shutil
import subprocess
import tempfile
import unittest

REPO = os.environ["REPO_DIR"]
PWSH = os.environ.get("PWSH", "pwsh")

PRELUDE = r"""
$ErrorActionPreference = 'Stop'
function Get-Functions($path, $names) {
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($path, [ref]$null, [ref]$null)
    $defs = $ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true)
    $text = ($defs | Where-Object { $names -contains $_.Name } | ForEach-Object { $_.Extent.Text }) -join "`n"
    return $text
}
"""


def run(cmd, **kw):
    return subprocess.run(cmd, capture_output=True, text=True, **kw)


def pwsh(script, env=None, **kw):
    env = dict(env or os.environ, NO_COLOR="1", DOTNET_SYSTEM_GLOBALIZATION_INVARIANT="1")
    return run([PWSH, "-NoProfile", "-NonInteractive", "-Command", PRELUDE + script], env=env, **kw)


def read(name):
    with open(os.path.join(REPO, name), newline="") as f:
        return f.read()


class Scripts(unittest.TestCase):
    def test_no_plaintext_git_or_keyserver_urls(self):
        for name in ("scripts/get-be.ps1", "scripts/prepare-be.ps1"):
            text = read(name)
            self.assertNotIn("git://", text, name)
            self.assertNotIn("hkp://", text, name)

    def test_the_powershell_scripts_parse(self):
        for name in ("scripts/get-be.ps1", "scripts/prepare-be.ps1", "scripts/clean-be.ps1"):
            r = pwsh("$e = $null; [System.Management.Automation.Language.Parser]::ParseFile("
                     "'%s', [ref]$null, [ref]$e) | Out-Null; $e | ForEach-Object { $_.Message }; "
                     "exit $e.Count" % os.path.join(REPO, name))
            self.assertEqual(r.returncode, 0, name + ": " + r.stdout + r.stderr)

    def test_relaunch_arguments_name_only_parameters_and_keep_spaces(self):
        r = pwsh(r"""
            $path = '%s'
            $text = [IO.File]::ReadAllText($path)
            $ast = [System.Management.Automation.Language.Parser]::ParseFile($path, [ref]$null, [ref]$null)
            $declared = $ast.ParamBlock.Parameters | ForEach-Object { $_.Name.VariablePath.UserPath }
            $start = $text.IndexOf('[string[]]$argList')
            $end = $text.IndexOf('Start-Process', $start)
            $block = $text.Substring($start, $end - $start).Replace('$MyInvocation.MyCommand.Path', '$scriptPath')
            $scriptPath = 'C:\Qubes builder\scripts\get-be.ps1'
            $builder = 'C:\Qubes builder'
            $GIT_SUBDIR = 'Qubes OS'
            $verify = $true
            Invoke-Expression $block
            @{ declared = @($declared); args = @($argList) } | ConvertTo-Json -Compress
        """ % os.path.join(REPO, "scripts/get-be.ps1"))
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        data = json.loads(r.stdout)
        launcher = {"-ExecutionPolicy", "-NoProfile", "-NoExit", "-File"}
        declared = {"-" + name.lower() for name in data["declared"]}
        args = data["args"]
        for arg in args:
            if arg.startswith("-"):
                self.assertTrue(arg in launcher or arg.lower() in declared,
                                "%r is not a parameter of the script" % arg)
        self.assertIn('"C:\\Qubes builder"', args)
        self.assertIn('"Qubes OS"', args)
        self.assertIn('"C:\\Qubes builder\\scripts\\get-be.ps1"', args)


class KeyChecks(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.work = tempfile.mkdtemp(prefix="keys")
        cls.maker = cls.work + "/maker"
        os.mkdir(cls.maker, 0o700)
        env = dict(os.environ, GNUPGHOME=cls.maker)

        def gpg(*args, **kw):
            r = run(["gpg", "--batch", "--yes"] + list(args), env=env, **kw)
            assert r.returncode == 0, (args, r.stderr)
            return r

        cls.fpr = {}
        users = {"A": ("A", "a"), "B": ("B", "b"), "C": ("C", "c"),
                 "D": ("Mallory TRUST_ULTIMATE", "mallory")}
        for name, (user, mail) in users.items():
            gpg("--pinentry-mode", "loopback", "--passphrase", "", "--quick-gen-key",
                "%s <%s@example.invalid>" % (user, mail), "ed25519", "sign", "never")
            out = gpg("--with-colons", "--fingerprint", "%s@example.invalid" % mail).stdout
            cls.fpr[name] = re.search(r"^fpr:::::::::([0-9A-F]{40}):", out, re.M).group(1)
        gpg("--pinentry-mode", "loopback", "--passphrase", "", "--default-key", cls.fpr["A"],
            "--quick-sign-key", cls.fpr["B"])
        for name in users:
            with open("%s/%s.asc" % (cls.work, name), "w") as f:
                f.write(gpg("--armor", "--export", cls.fpr[name]).stdout)

        cls.repo = cls.work + "/repo"
        os.mkdir(cls.repo)
        genv = dict(env, GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@example.invalid",
                    GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@example.invalid")

        def git(*args):
            r = run(["git", "-C", cls.repo] + list(args), env=genv)
            assert r.returncode == 0, (args, r.stderr)

        git("init", "-q")
        git("commit", "-q", "--allow-empty", "-m", "x")
        git("-c", "user.signingkey=" + cls.fpr["B"], "tag", "-s", "-m", "t", "by-b")
        git("-c", "user.signingkey=" + cls.fpr["C"], "tag", "-s", "-m", "t", "by-c")
        git("-c", "user.signingkey=" + cls.fpr["D"], "tag", "-s", "-m", "t", "by-d")
        git("tag", "-a", "-m", "t", "unsigned")

        cls.home = cls.work + "/verify"
        os.mkdir(cls.home, 0o700)
        cls.env = dict(os.environ, GNUPGHOME=cls.home)
        for name in users:
            assert run(["gpg", "--batch", "--import", "%s/%s.asc" % (cls.work, name)],
                       env=cls.env).returncode == 0
        for name, files in (("master", ("A",)), ("developers", ("B", "C", "D"))):
            with open("%s/%s.asc" % (cls.work, name), "w") as out:
                for f in files:
                    with open("%s/%s.asc" % (cls.work, f)) as part:
                        out.write(part.read())
        r = run(["gpg", "--batch", "--import-ownertrust"], env=cls.env,
                input="%s:6:\n" % cls.fpr["C"])
        assert r.returncode == 0, r.stderr

    @classmethod
    def tearDownClass(cls):
        for home in (cls.maker, cls.home):
            run(["gpgconf", "--kill", "all"], env=dict(os.environ, GNUPGHOME=home))
        shutil.rmtree(cls.work, ignore_errors=True)

    calls = 0

    def verify(self, fingerprint):
        KeyChecks.calls += 1
        r = pwsh(
            "Invoke-Expression (Get-Functions '%(script)s' @('VerifyBuilderTag')); "
            "Set-Location '%(repo)s'; $result = [ordered]@{}; $n = 0; "
            "foreach ($tag in 'by-b', 'by-c', 'by-d', 'unsigned') { $n++; "
            "  $result[$tag] = [bool](VerifyBuilderTag 'gpg' 'git' $tag '%(work)s/master.asc' "
            "    '%(work)s/developers.asc' '%(fpr)s' \"%(work)s/isolated-%(call)d-$n\") }; "
            "$result['home'] = $env:GNUPGHOME; $result | ConvertTo-Json -Compress"
            % {"script": os.path.join(REPO, "scripts/get-be.ps1"), "repo": self.repo,
               "work": self.work, "fpr": fingerprint, "call": KeyChecks.calls}, env=self.env)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        return json.loads(r.stdout.strip().splitlines()[-1])

    def test_the_old_check_trusted_any_key_in_the_keyring(self):
        r = run(["git", "-C", self.repo, "tag", "-v", "by-c"], env=self.env)
        self.assertEqual(r.returncode, 0, "git tag -v refused the uncertified key")

    def test_the_user_id_of_the_signer_can_say_trust_ultimate(self):
        r = run(["git", "-C", self.repo, "verify-tag", "--raw", "by-d"], env=self.env)
        self.assertEqual(r.returncode, 0, "git verify-tag refused the uncertified key")
        self.assertRegex(r.stderr, r"(?m)^\[GNUPG:\] GOODSIG \w+ Mallory TRUST_ULTIMATE ")
        self.assertRegex(r.stderr, r"(?m)^\[GNUPG:\] TRUST_UNDEFINED ")
        self.assertRegex(r.stderr, r"TRUST_(FULLY|ULTIMATE)")

    def test_tag_is_accepted_only_when_the_signer_is_certified_by_the_pinned_key(self):
        result = self.verify(self.fpr["A"])
        self.assertEqual({k: result[k] for k in ("by-b", "by-c", "by-d", "unsigned")},
                         {"by-b": True, "by-c": False, "by-d": False, "unsigned": False})

    def test_no_tag_and_option_like_tags_are_refused_without_running_git(self):
        r = pwsh(
            "Invoke-Expression (Get-Functions '%(script)s' @('VerifyBuilderTag')); "
            "function git { throw 'git was run' }; $result = @(); "
            "foreach ($tag in $null, '', '  ', '-v', '--raw') { "
            "  $result += [bool](VerifyBuilderTag 'gpg' 'git' $tag '%(work)s/master.asc' "
            "    '%(work)s/developers.asc' '%(fpr)s' \"%(work)s/refused\") }; "
            "ConvertTo-Json -Compress -InputObject $result; "
            "Test-Path '%(work)s/refused'"
            % {"script": os.path.join(REPO, "scripts/get-be.ps1"), "work": self.work,
               "fpr": self.fpr["A"]}, env=self.env)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        lines = r.stdout.strip().splitlines()
        self.assertEqual(json.loads(lines[-2]), [False] * 5)
        self.assertEqual(lines[-1], "False", "a keyring was created for a tag that was refused")

    def test_trust_in_the_users_own_keyring_does_not_count_and_is_not_changed(self):
        result = self.verify(self.fpr["A"])
        self.assertFalse(result["by-c"], "ownertrust of the user's keyring was used")
        self.assertEqual(result["home"], self.home)
        trust = run(["gpg", "--export-ownertrust"], env=self.env).stdout
        self.assertNotIn(self.fpr["A"], trust)
        self.assertIn(self.fpr["C"], trust)

    def test_only_the_full_fingerprint_matches(self):
        for fingerprint in ("0" * 40, self.fpr["A"][-16:]):
            result = self.verify(fingerprint)
            self.assertEqual([result[k] for k in ("by-b", "by-c", "by-d", "unsigned")],
                             [False] * 4, fingerprint)


class Unpack(unittest.TestCase):
    def test_tar_archive_is_extracted_into_the_target_directory(self):
        work = tempfile.mkdtemp(prefix="unpack")
        try:
            os.makedirs(work + "/src/inner")
            with open(work + "/src/inner/hello.txt", "w") as f:
                f.write("hello\n")
            self.assertEqual(run(["tar", "-C", work + "/src", "-cJf", work + "/pkg.tar.xz", "inner"]).returncode, 0)
            with open(work + "/7za", "w") as f:
                f.write('#!/bin/bash\nout="${3#-o}"; mkdir -p "$out"\n'
                        'case "$4" in\n'
                        '  *.xz) xz -dk -c "$4" > "$out/$(basename "${4%.xz}")" ;;\n'
                        '  *.tar) tar -xf "$4" -C "$out" ;;\n'
                        'esac\n')
            os.chmod(work + "/7za", 0o755)
            os.mkdir(work + "/logs")
            r = pwsh("""
                Invoke-Expression (Get-Functions '%(script)s' @('Unpack', 'Unpack7z', 'UnpackTar7z'))
                $7zip = '%(work)s/7za'
                $logDir = '%(work)s/logs'
                $pkgName = 'msys2'
                Unpack '%(work)s/pkg.tar.xz' '%(work)s/out'
                Test-Path '%(work)s/out/inner/hello.txt'
            """ % {"script": os.path.join(REPO, "scripts/prepare-be.ps1"), "work": work})
            self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
            self.assertEqual(r.stdout.strip().splitlines()[-1], "True", r.stdout)
        finally:
            shutil.rmtree(work, ignore_errors=True)


class BatchFiles(unittest.TestCase):
    def test_signing_failures_stop_the_build_and_timestamps_use_https_and_sha256(self):
        for name, count in (("scripts/sign.bat", 1), ("scripts/wix.bat", 1)):
            text = read(name)
            sign_lines = [line for line in text.splitlines() if "%SIGNTOOL% sign" in line]
            self.assertEqual(len(sign_lines), count, name)
            for line in sign_lines:
                self.assertIn("/fd sha256", line, name)
                self.assertIn("/td sha256", line, name)
                self.assertIn("/tr https://", line, name)
                self.assertNotRegex(line, r"\s/t\s", name)
            lines = text.splitlines()
            index = next(i for i, line in enumerate(lines) if "%SIGNTOOL% sign" in line)
            self.assertRegex(lines[index + 1], r"^\s*if errorlevel 1 \($", name)
            self.assertRegex(lines[index + 3], r"^\s*exit 1$", name)
            self.assertNotIn("http://timestamp", text, name)


if __name__ == "__main__":
    unittest.main(verbosity=2)
