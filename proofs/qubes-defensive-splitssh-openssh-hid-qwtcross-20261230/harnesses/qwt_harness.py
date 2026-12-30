#!/usr/bin/env python3
"""Checks the changes to qubes-windows-tools-cross without a Windows host.

 - the WiX source is parsed with lxml and the custom actions, their
   conditions and the features are checked against each other;
 - make -n shows the compile lines of the real Makefile, and the hardening
   flags the Makefile defines are used by mingw-w64 gcc to build a DLL whose
   PE header and imports are read with objdump;
 - the %prep lines of the spec that touch the WiX source run in a scratch
   directory with a read-only source directory;
 - diskpart.ps1 is parsed with PowerShell 7 and checked as text, and
   qnetwork_setup.bat is checked as text. Neither was run: there is no
   Windows here, so these checks only say what the scripts contain.

REPO_DIR  checkout of qubes-windows-tools-cross
PWSH      PowerShell 7 executable (default: pwsh)
"""
import hashlib
import os
import re
import shutil
import subprocess
import tempfile
import unittest

from lxml import etree

REPO = os.environ["REPO_DIR"]
NS = {"w": "http://schemas.microsoft.com/wix/2006/wi"}
HARDEN_WORDS = ("-fstack-protector-strong", "--dynamicbase", "--high-entropy-va",
                "--nxcompat")


def run(cmd, **kw):
    return subprocess.run(cmd, capture_output=True, text=True, **kw)


def read(name, mode="r"):
    with open(os.path.join(REPO, name), mode) as f:
        return f.read()


def digest(path):
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


class Wix(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        text = read("qubes-tools-combined.wxs").replace("#VERSION#", "4.1.70")
        cls.root = etree.fromstring(text.encode())

    def xp(self, path):
        return self.root.xpath(path, namespaces=NS)

    def test_the_source_is_well_formed_and_sequence_actions_exist(self):
        actions = {a.get("Id") for a in self.xp("//w:CustomAction")}
        for c in self.xp("//w:InstallExecuteSequence/w:Custom"):
            self.assertIn(c.get("Action"), actions, c.get("Action"))

    def test_system_actions_start_the_system_interpreters(self):
        values = [e.get("Value") for e in self.xp("//w:SetProperty | //w:CustomAction")
                  if e.get("Value")]
        starters = [v for v in values if re.search(r"(?i)\b(cmd|powershell)\.exe", v)]
        self.assertEqual(len(starters), 3, starters)
        for v in starters:
            self.assertRegex(v, r'^"\[System64Folder\]', v)

    def test_disable_services_and_driver_signing_only_run_on_install(self):
        cond = {c.get("Action"): " ".join((c.text or "").split())
                for c in self.xp("//w:InstallExecuteSequence/w:Custom")}
        self.assertEqual(cond["DisableSvc"], 'NOT REMOVE~="ALL"')
        self.assertEqual(cond["Set_DisableSvc"], 'NOT REMOVE~="ALL"')
        self.assertEqual(cond["SignQvideoDriver"], "$qvideo=3")

    def test_disable_uac_is_not_selected_by_default(self):
        feature = self.xp("//w:Feature[@Id='DisableUac']")[0]
        self.assertGreater(int(feature.get("Level", "1")), 1)


class Makefile(unittest.TestCase):
    def dry_run(self):
        r = run(["make", "-n", "-C", REPO, "devcon.exe",
                 "qubes-vmm-xen-win-pvdrivers-xeniface",
                 "qubes-vmm-xen-windows-pvdrivers", "PWD=/w"])
        self.assertEqual(r.returncode, 0, r.stderr)
        return r.stdout.replace("\\\n", " ").splitlines()

    def test_the_three_mingw_builds_use_the_hardening_flags(self):
        lines = self.dry_run()
        for output in ("devcon.exe", "xencontrol.dll", "libxenvchan.dll"):
            compile_line = [line for line in lines if "-o /w/bin/x64/" + output in line]
            self.assertEqual(len(compile_line), 1, output)
            for word in HARDEN_WORDS:
                self.assertIn(word, compile_line[0], "%s lacks %s" % (output, word))

    def test_hardened_dll_links_without_libssp_and_keeps_pe_mitigations(self):
        r = run(["make", "-C", REPO, "--no-print-directory", "--eval",
                 "show: ; @echo $(HARDEN_DLL)", "show"])
        flags = r.stdout.split()
        for word in HARDEN_WORDS:
            self.assertTrue(any(word in f for f in flags), word)
        work = tempfile.mkdtemp(prefix="qwt")
        try:
            with open(work + "/t.c", "w") as f:
                f.write('#include <windows.h>\n#include <string.h>\n'
                        '__declspec(dllexport) int f(const char *s)'
                        ' { char b[32]; strcpy(b, s); return b[0] + (int)strlen(b); }\n'
                        'BOOL WINAPI DllMain(HINSTANCE h, DWORD r, LPVOID l)'
                        ' { (void)h; (void)r; (void)l; return TRUE; }\n')
            cc = "x86_64-w64-mingw32-gcc"
            r = run([cc, "-shared", "t.c"] + flags + ["-o", "t.dll"], cwd=work)
            self.assertEqual(r.returncode, 0, r.stderr)
            r = run([cc] + [f for f in flags if f.startswith("-f")] + ["-c", "t.c", "-o", "t.o"], cwd=work)
            self.assertEqual(r.returncode, 0, r.stderr)
            nm = run(["x86_64-w64-mingw32-nm", "t.o"], cwd=work).stdout
            self.assertIn("__stack_chk_fail", nm)
            headers = run(["x86_64-w64-mingw32-objdump", "-p", "t.dll"], cwd=work).stdout
            self.assertNotIn("libssp", headers)
            for bit in ("DYNAMIC_BASE", "HIGH_ENTROPY_VA", "NX_COMPAT"):
                self.assertIn(bit, headers)
        finally:
            shutil.rmtree(work, ignore_errors=True)


class Spec(unittest.TestCase):
    def test_version_substitution_leaves_the_source_file_alone(self):
        spec = read("qubes-windows-tools.spec.in")
        start = spec.index("# set version to Wix source file")
        lines = spec[start:spec.index("mkdir -p include", start)]
        work = tempfile.mkdtemp(prefix="spec")
        try:
            sources = work + "/SOURCES"
            build = work + "/BUILD"
            os.mkdir(sources)
            os.mkdir(build)
            wxs = sources + "/qubes-tools-combined.wxs"
            shutil.copy(os.path.join(REPO, "qubes-tools-combined.wxs"), wxs)
            before = digest(wxs)
            os.chmod(sources, 0o555)
            script = lines.replace("%{S:18}", wxs).replace("%{version}", "4.1.70")
            r = run(["bash", "-eu", "-c", script], cwd=build)
            os.chmod(sources, 0o755)
            self.assertEqual(r.returncode, 0, r.stderr)
            self.assertEqual(digest(wxs), before)
            with open(build + "/qubes-tools-combined.wxs") as f:
                out = f.read()
            self.assertIn('Version="4.1.70"', out)
            self.assertNotIn("#VERSION#", out)
        finally:
            os.chmod(work + "/SOURCES", 0o755)
            shutil.rmtree(work, ignore_errors=True)


class Scripts(unittest.TestCase):
    def test_network_script_sets_and_uses_the_secondary_dns(self):
        text = read("qnetwork_setup.bat", "rb").decode()
        self.assertRegex(text, r"do set QSECDNS=%%i\r\n")
        self.assertRegex(text, r"index=2\r\n")
        assigned = set(re.findall(r"set (\w+)=", text))
        for line in text.splitlines():
            self.assertEqual(line.count('"') % 2, 0, line)
            for name in re.findall(r"%(\w+)%", line):
                self.assertIn(name, assigned, line)
        adds = [line for line in text.splitlines() if "add dnsservers" in line]
        self.assertEqual(len(adds), 1)
        self.assertRegex(adds[0], r"^\s*netsh int ipv4 add dnsservers name=%QINDEX% "
                                  r"address=%QSECDNS% index=2$")

    def test_volume_script_parses_and_restricts_the_log_directory(self):
        r = run([os.environ.get("PWSH", "pwsh"), "-NoProfile", "-NonInteractive", "-Command",
                 "$e = $null; [System.Management.Automation.Language.Parser]::ParseFile("
                 "'%s', [ref]$null, [ref]$e) | Out-Null; $e | ForEach-Object { $_.Message }; "
                 "exit $e.Count" % os.path.join(REPO, "diskpart.ps1")],
                env=dict(os.environ, NO_COLOR="1", DOTNET_SYSTEM_GLOBALIZATION_INVARIANT="1"))
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        text = read("diskpart.ps1")
        self.assertEqual(text.count("{"), text.count("}"))
        acl = [line for line in text.splitlines() if line.startswith("icacls")]
        self.assertEqual(len(acl), 1)
        self.assertIn("'Q:\\QubesLogs'", acl[0])
        self.assertIn("/inheritance:r", acl[0])
        grants = re.findall(r"'(\*S-[\d-]+):\(OI\)\(CI\)F'", acl[0])
        self.assertEqual(sorted(grants), ["*S-1-5-18", "*S-1-5-32-544"])
        removed = re.search(r"/remove:g ((?:'\*S-[\d-]+' ?)+)", acl[0]).group(1)
        self.assertEqual(sorted(re.findall(r"\*S-[\d-]+", removed)),
                         ["*S-1-1-0", "*S-1-5-11", "*S-1-5-32-545"])


if __name__ == "__main__":
    unittest.main(verbosity=2)
