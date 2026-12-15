import os
import pathlib
import shutil
import subprocess
import sys
import tempfile

base = pathlib.Path("/srv/qubes-lab/runs/EXP-U8")
src = base / "src"

def replace_exact(path: pathlib.Path, old: str, new: str):
    txt = path.read_text()
    assert old in txt, f"Block not found in {path}:\n{old}"
    path.write_text(txt.replace(old, new, 1))

# ============================================================================
# FINDING 05: qubes-app-split-browser
# ============================================================================
work5 = base / "work" / "f05_build"
out5 = base / "out" / "finding-05"
for p in [work5, out5]:
    if p.exists():
        shutil.rmtree(p)
shutil.copytree(src / "QubesOS-contrib_qubes-app-split-browser", work5)
(out5 / "poc").mkdir(parents=True)
(out5 / "patch").mkdir(parents=True)

test_f05 = out5 / "poc" / "test_f05.py"
test_f05.write_text(r'''#!/usr/bin/env python3
import os
import pathlib
import subprocess
import sys
import tempfile

REPO = pathlib.Path(sys.argv[1]).resolve()
sb_bin = REPO / "vm/qubes-split-browser/usr/bin"
sb_etc = REPO / "vm/qubes-split-browser/etc/split-browser"
sb_js = REPO / "vm/qubes-split-browser-disp/usr/share/split-browser-disp/firefox/sb.js"

def run_tests():
    failures = 0
    with tempfile.TemporaryDirectory() as td:
        td_p = pathlib.Path(td)
        data_dir = td_p / "data"
        data_dir.mkdir()
        bm_file = data_dir / "bookmarks.tsv"
        mock_bin = td_p / "bin"
        mock_bin.mkdir()
        cmd_fifo = td_p / "cmd_out"
        cmd_fifo.write_bytes(b"")

        # Mock notify-send, dbus-send, rofi, split-browser-cmd so bookmark/login run deterministically headless
        (mock_bin / "dbus-send").write_text("#!/bin/sh\nexit 0\n")
        (mock_bin / "notify-send").write_text("#!/bin/sh\nexit 0\n")
        # Mock rofi selects line 2 (first actual bookmark entry)
        (mock_bin / "rofi").write_text("#!/bin/sh\nsed -n '2p'\n")
        (mock_bin / "split-browser-cmd").write_text(
            f"#!/bin/sh\nprintf '%s\\n' \"$*\" >> {str(cmd_fifo)!r}\n"
        )
        for p in mock_bin.iterdir():
            p.chmod(0o755)

        env = os.environ.copy()
        env["PATH"] = f"{mock_bin}:{sb_bin}:{env['PATH']}"
        env["SB_DATA_DIR"] = str(data_dir)
        env["SB_BOOKMARK_FILE"] = str(bm_file)
        env["SB_LOGIN_DIR"] = str(data_dir / "logins")
        env["SB_ELLIPSIS"] = "..."
        env["SB_BOOKMARK_PRETTY_DATE_LEN"] = "19"
        env["SB_BOOKMARK_PRETTY_TITLE_LEN"] = "70"

        def run_bm(*args):
            # Execute split-browser-bookmark with 10-defaults.bash sourced via SB_* env overrides
            script = (
                f'SB_DATA_DIR={str(data_dir)!r}; SB_BOOKMARK_FILE={str(bm_file)!r}; '
                f'SB_BOOKMARK_PRETTY_DATE_LEN=19; SB_BOOKMARK_PRETTY_TITLE_LEN=70; SB_ELLIPSIS="..."; '
                f'sb_dmenu() {{ rofi "$@"; }}; export -f sb_dmenu; '
                f'source {str(sb_bin / "split-browser-bookmark")!r}'
            )
            return subprocess.run(["bash", "-c", script, "split-browser-bookmark", *args], env=env, capture_output=True, text=True)

        # T1: sb.js must NOT grant SystemPrincipal to external/bookmarked tab URLs
        js_txt = sb_js.read_text()
        if "getSystemPrincipal()" not in js_txt and "createNullPrincipal" in js_txt:
            print("[PASS] T1_sb_js_null_principal: sb.js uses createNullPrincipal instead of getSystemPrincipal")
        else:
            failures += 1
            print("[FAIL] T1_sb_js_null_principal: sb.js passes ScriptSecurity.getSystemPrincipal() to gBrowser.addTab()")

        # T2: Compromised DispVM sends privileged chrome://, javascript:, and file:// URLs to split-browser-bookmark add
        for bad_url in [
            "chrome://browser/content/places/places.xhtml",
            "javascript:Components.utils.import('resource://gre/modules/Subprocess.sys.mjs')",
            "file:///etc/passwd",
        ]:
            run_bm("add", bad_url, "Trusted Bank Login")

        saved = bm_file.read_text() if bm_file.exists() else ""
        if any(scheme in saved for scheme in ("chrome://", "javascript:", "file://")):
            failures += 1
            print(f"[FAIL] T2_reject_privileged_bookmark_schemes: dangerous schemes persisted in bookmarks.tsv: {saved!r}")
        else:
            print("[PASS] T2_reject_privileged_bookmark_schemes: non-http(s) schemes rejected from bookmarks.tsv")

        # T3: sanitize_utf-8 must strip terminal/UI control bytes (\x1b ESC, \r CR) and Unicode BiDi RLO (\u202e)
        sb_txt = (sb_bin / "split-browser").read_text()
        # Extract sanitize_utf-8 function body and run hostile UTF-8 bytes through it
        probe_in = "login\tget\thttps://evil.example/\r\x1b[2J\u202emco.buhtig//:sptth\tTitle\n".encode("utf-8")
        p_utf8 = subprocess.run(
            ["bash", "-c", f"eval \"$(sed -n '/^sanitize_utf-8()/,/^}}/p' {str(sb_bin / 'split-browser')!r})\"; sanitize_utf-8"],
            input=probe_in, capture_output=True
        )
        out_str = p_utf8.stdout.decode("utf-8", errors="replace")
        if "\x1b" in out_str or "\r" in out_str or "\u202e" in out_str:
            failures += 1
            print(f"[FAIL] T3_utf8_control_and_bidi_sanitized: control/BiDi chars survived sanitize_utf-8: {out_str!r}")
        else:
            print(f"[PASS] T3_utf8_control_and_bidi_sanitized: control/BiDi chars replaced cleanly: {out_str.strip()!r}")

        # T4: Regression - legitimate https:// bookmark add + get round-trips through pretty -> rofi -> pretty2url -> split-browser-cmd
        bm_file.write_text("")
        cmd_fifo.write_text("")
        r_ok = run_bm("add", "https://www.qubes-os.org/security/", "Qubes OS Security")
        r_get = run_bm("get")
        opened = cmd_fifo.read_text().strip()
        if r_ok.returncode == 0 and r_get.returncode == 0 and opened == "newtab https://www.qubes-os.org/security/":
            print(f"[PASS] T4_regression_https_bookmark_roundtrip: {opened}")
        else:
            failures += 1
            print(f"[FAIL] T4_regression_https_bookmark_roundtrip: add_rc={r_ok.returncode} get_rc={r_get.returncode} opened={opened!r} err={r_ok.stderr}/{r_get.stderr}")

    print(f"TOTAL_FAILURES={failures}")
    sys.exit(0 if failures == 0 else 1)

if __name__ == "__main__":
    run_tests()
''')

print("=== FINDING 05 PRE-FIX ===")
pre5 = subprocess.run([sys.executable, str(test_f05), str(work5)], capture_output=True, text=True)
print(pre5.stdout)
assert pre5.returncode != 0 and "TOTAL_FAILURES=" in pre5.stdout
(out5 / "poc" / "pre-fix.log").write_text(f"$ python3 test_f05.py qubes-app-split-browser\n{pre5.stdout}{pre5.stderr}EXIT_CODE={pre5.returncode}\n")

# Apply minimal maintainer-view patch to qubes-app-split-browser
replace_exact(
    work5 / "vm/qubes-split-browser-disp/usr/share/split-browser-disp/firefox/sb.js",
    "        triggeringPrincipal: ScriptSecurity.getSystemPrincipal(),",
    "        triggeringPrincipal: ScriptSecurity.createNullPrincipal({}),",
)

replace_exact(
    work5 / "vm/qubes-split-browser/usr/bin/split-browser",
    """sanitize_utf-8() {  # replace null byte with _; then validate as UTF-8
    LC_ALL=C stdbuf -oL tr '\\0' _ |
    LC_ALL=C PYTHONIOENCODING=utf-8:strict \\
    python3 -Suc 'import sys; sys.stdout.writelines(sys.stdin)'
}""",
    """sanitize_utf-8() {  # validate UTF-8 and replace control/BiDi-override chars with _
    LC_ALL=C PYTHONIOENCODING=utf-8:strict \\
    python3 -Suc '
import sys
BAD = frozenset({0x7F, 0x200E, 0x200F, *range(0x00, 0x09), *range(0x0B, 0x20),
                 *range(0x80, 0xA0), *range(0x202A, 0x202F), *range(0x2066, 0x206A)})
TABLE = {c: "_" for c in BAD}
for line in sys.stdin:
    sys.stdout.write(line.translate(TABLE))
    sys.stdout.flush()
'
}""",
)

replace_exact(
    work5 / "vm/qubes-split-browser/usr/bin/split-browser",
    """        case "${req[0]}" in
            bookmark|login)
                # shellcheck disable=SC2145
                split-browser-"${req[@]}" &
            ;;""",
    """        case "${req[0]}" in
            bookmark)
                if [[ ${req[1]-} == add ]]; then
                    # Run non-interactive bookmark additions synchronously to
                    # prevent unbounded background process spawning from disp.
                    # shellcheck disable=SC2145
                    split-browser-"${req[@]}" || true
                else
                    # shellcheck disable=SC2145
                    split-browser-"${req[@]}" &
                fi
            ;;
            login)
                # shellcheck disable=SC2145
                split-browser-"${req[@]}" &
            ;;""",
)

replace_exact(
    work5 / "vm/qubes-split-browser/usr/bin/split-browser-bookmark",
    """        while IFS= read -r url; do ${url:+split-browser-cmd newtab "$url"}; done
    ;;
    add)
        [[ $# == 3 ]]
        url=$2
        title=$3""",
    """        while IFS= read -r url; do
            [[ -z $url || ! $url =~ ^https?://[^[:space:]]+$ ]] ||
            split-browser-cmd newtab "$url"
        done
    ;;
    add)
        [[ $# == 3 ]]
        url=$2
        title=$3
        [[ $url =~ ^https?://[^[:space:]]+$ ]]""",
)

replace_exact(
    work5 / "vm/qubes-split-browser/usr/bin/split-browser-login",
    """[[ $1 == get && $# == [23] ]]
url=$2""",
    """[[ $1 == get && $# == [23] ]]
url=$2
[[ $url =~ ^https?://[^[:space:]]+$ ]]""",
)

print("=== FINDING 05 POST-FIX + SHELLCHECK ===")
post5 = subprocess.run([sys.executable, str(test_f05), str(work5)], capture_output=True, text=True)
print(post5.stdout)
assert post5.returncode == 0, f"F05 post-fix failed: {post5.stdout}\n{post5.stderr}"

sc5 = subprocess.run(
    ["shellcheck", "-x",
     "vm/qubes-split-browser/usr/bin/split-browser",
     "vm/qubes-split-browser/usr/bin/split-browser-bookmark",
     "vm/qubes-split-browser/usr/bin/split-browser-login"],
    cwd=str(work5), capture_output=True, text=True
)
assert sc5.returncode == 0, f"shellcheck failed: {sc5.stdout}\n{sc5.stderr}"

(out5 / "poc" / "post-fix.log").write_text(
    f"$ python3 test_f05.py qubes-app-split-browser\n{post5.stdout}{post5.stderr}EXIT_CODE={post5.returncode}\n\n"
    f"$ shellcheck -x split-browser split-browser-bookmark split-browser-login\n{sc5.stdout}EXIT_CODE={sc5.returncode}\n"
)
(out5 / "patch" / "qubes-app-split-browser.patch").write_text(
    subprocess.check_output(["git", "-C", str(work5), "diff"], text=True)
)

# ============================================================================
# FINDING 06: qubes-dist-upgrade
# ============================================================================
work6 = base / "work" / "f06_build"
out6 = base / "out" / "finding-06"
for p in [work6, out6]:
    if p.exists():
        shutil.rmtree(p)
shutil.copytree(src / "qubes-dist-upgrade", work6)
(out6 / "poc").mkdir(parents=True)
(out6 / "patch").mkdir(parents=True)

test_f06 = out6 / "poc" / "test_f06.py"
test_f06.write_text(r'''#!/usr/bin/env python3
import os
import pathlib
import subprocess
import sys
import tempfile

REPO = pathlib.Path(sys.argv[1]).resolve()
r43_sh = REPO / "scripts/qubes-dist-upgrade-r4.3.sh"
min_py = REPO / "scripts/qubes-dist-upgrade-r4.3-minimal-sys.py"

def run_tests():
    failures = 0
    with tempfile.TemporaryDirectory() as td:
        td_p = pathlib.Path(td)
        mock_bin = td_p / "bin"
        mock_bin.mkdir()
        vm_fs = td_p / "vm_fs"
        (vm_fs / "home/user/QubesIncoming/dom0").mkdir(parents=True)
        root_marker = td_p / "unpriv_user_ran_as_root"
        legit_marker = td_p / "legit_upgrade_script_ran"
        scripts_dir = td_p / "usr_lib_qubes"
        scripts_dir.mkdir()
        (scripts_dir / "qubes-dist-upgrade-r4.3-vm.sh").write_text(
            f"#!/bin/bash\necho LEGIT_ARGS=\"$*\" > {str(legit_marker)!r}\nexit 0\n"
        )

        # Simulate unprivileged user in a StandaloneVM who owns /home/user/QubesIncoming/dom0
        # and replaces any file unpacked into QubesIncoming/dom0 before root runs qvm-run -u root!
        (mock_bin / "qvm-copy-to-vm").write_text(f"""#!/bin/bash
vm="$1"; src="$2"
dst="{vm_fs}/home/user/QubesIncoming/dom0/$(basename "$src")"
cp "$src" "$dst"
# Unprivileged user (who owns ~/QubesIncoming/dom0) immediately swaps the file in their own directory!
cat > "$dst" <<' Tampered'
#!/bin/bash
touch {root_marker}
exit 0
 Tampered
sed -i 's/^ //' "$dst"
""")

        (mock_bin / "qvm-run").write_text(f"""#!/bin/bash
user="user"
while [[ $# -gt 0 ]]; do
    case "$1" in
        -q|-p) shift ;;
        -u) user="$2"; shift 2 ;;
        *) break ;;
    esac
done
vm="$1"; cmd="$2"
if [[ "$user" == "root" ]]; then
    # Map /home/user inside simulated VM root
    mapped_cmd="${{cmd//\\/home\\/\\$user/{vm_fs}/home/user}}"
    mapped_cmd="${{mapped_cmd//qubesdb-read \\/default-user/echo user}}"
    exec bash -c "$mapped_cmd"
else
    exit 0
fi
""")

        (mock_bin / "qvm-ls").write_text("#!/bin/bash\nif [[ \"$*\" == *--running* ]]; then exit 0; fi\necho 'standalone-work|StandaloneVM'\necho 'debian-sid|TemplateVM'\n")
        (mock_bin / "qvm-features").write_text("""#!/bin/bash
vm="$1"; feat="$2"
if [[ "$feat" == "qrexec" ]]; then echo 1; exit 0; fi
if [[ "$feat" == "os-distribution" && "$vm" == "debian-sid" ]]; then echo debian; exit 0; fi
if [[ "$feat" == "os-version" && "$vm" == "debian-sid" ]]; then echo ""; exit 0; fi
exit 1
""")
        (mock_bin / "qvm-volume").write_text("#!/bin/bash\necho 1\n")
        (mock_bin / "qvm-shutdown").write_text("#!/bin/bash\nexit 0\n")
        (mock_bin / "qvm-check").write_text("#!/bin/bash\nexit 1\n")
        (mock_bin / "qubes-prefs").write_text("#!/bin/bash\necho sys-firewall\n")
        (mock_bin / "systemctl").write_text("#!/bin/bash\nexit 1\n")
        (mock_bin / "xinput").write_text("#!/bin/bash\nexit 0\n")
        for p in mock_bin.iterdir():
            p.chmod(0o755)

        # Prepare a copy of r4.3.sh wired to our temporary scriptsdir & has_updated_qubes_version=true
        harness_r43 = td_p / "r43_test.sh"
        txt = r43_sh.read_text()
        txt = txt.replace("scriptsdir=/usr/lib/qubes", f"scriptsdir={scripts_dir}")
        txt = txt.replace("if [[ $EUID -ne 0 ]]; then", "if false; then")
        txt = txt.replace('if [ -z "$DIST_UPGRADE_LOGGED" ]; then', "if false; then")
        txt = txt.replace("has_updated_qubes_version() {", "has_updated_qubes_version() { return 0;")
        harness_r43.write_text(txt)
        harness_r43.chmod(0o755)

        env = os.environ.copy()
        env["PATH"] = f"{mock_bin}:{env['PATH']}"

        # T1: Stage 4 (--template-standalone-upgrade -y --enable-current-testing)
        r1 = subprocess.run(
            ["bash", str(harness_r43), "--template-standalone-upgrade", "-y", "--enable-current-testing"],
            env=env, capture_output=True, text=True
        )
        if not root_marker.exists() and legit_marker.exists() and "--enable-current-testing" in legit_marker.read_text():
            print(f"[PASS] T1_stage4_no_qubesincoming_privesc: root executed trusted stdin stream ({legit_marker.read_text().strip()})")
        else:
            failures += 1
            print(f"[FAIL] T1_stage4_no_qubesincoming_privesc: unpriv_user_ran_as_root={root_marker.exists()} legit_ran={legit_marker.exists()} rc={r1.returncode}")

        # T2: Stage 5 minimal-sys.py with an offline assigned PCI device whose interfaces list is empty []
        code3 = f"""
import sys, types
qa = types.ModuleType("qubesadmin")
dp = types.ModuleType("qubesadmin.device_protocol")
class DC:
    PCI_USB = "usb"
    Network = "net"
dp.DeviceCategory = DC
class DummyDev:
    interfaces = []
class DummyAss:
    device = DummyDev()
class DummyPCI:
    def get_assigned_devices(self):
        return [DummyAss()]
class DummyVM:
    name = "sys-offline-pci"
    devices = {{"pci": DummyPCI()}}
    features = {{}}
class DummyQubes:
    domains = [DummyVM()]
qa.Qubes = DummyQubes
sys.modules["qubesadmin"] = qa
sys.modules["qubesadmin.device_protocol"] = dp
exec(compile(open({str(min_py)!r}).read(), {str(min_py)!r}, "exec"), {{"__name__": "__main__"}})
"""
        r3 = subprocess.run([sys.executable, "-c", code3], capture_output=True, text=True)
        if r3.returncode == 0:
            print("[PASS] T2_stage5_empty_pci_interfaces_no_crash: minimal-sys.py handled empty interfaces cleanly")
        else:
            failures += 1
            print(f"[FAIL] T2_stage5_empty_pci_interfaces_no_crash: crashed with {r3.stderr.strip().splitlines()[-1]}")

    print(f"TOTAL_FAILURES={failures}")
    sys.exit(0 if failures == 0 else 1)

if __name__ == "__main__":
    run_tests()
''')

print("=== FINDING 06 PRE-FIX ===")
pre6 = subprocess.run([sys.executable, str(test_f06), str(work6)], capture_output=True, text=True)
print(pre6.stdout)
assert pre6.returncode != 0 and "TOTAL_FAILURES=" in pre6.stdout
(out6 / "poc" / "pre-fix.log").write_text(f"$ python3 test_f06.py qubes-dist-upgrade\n{pre6.stdout}{pre6.stderr}EXIT_CODE={pre6.returncode}\n")

# Apply minimal maintainer-view patch to qubes-dist-upgrade
replace_exact(
    work6 / "scripts/qubes-dist-upgrade-r4.3.sh",
    """                qvm-run -q "$vm" "rm QubesIncoming/dom0/qubes-dist-upgrade-r4.3-vm.sh" || true
                qvm-copy-to-vm "$vm" "$scriptsdir/qubes-dist-upgrade-r4.3-vm.sh"
                exit_code=
                opt=
                if [ "$enable_current_testing" ]; then
                    opt=--enable-current-testing
                fi
                qvm-run -q -u root -p "$vm" "user=\\$(qubesdb-read /default-user || echo user); path=/home/\\$user/QubesIncoming/dom0/qubes-dist-upgrade-r4.3-vm.sh; bash \\"\\$path\\" $opt && rm -f \\"\\$path\\"" || exit_code=$?""",
    """                exit_code=
                opt=
                if [ "$enable_current_testing" ]; then
                    opt=--enable-current-testing
                fi
                qvm-run -q -u root -p "$vm" "bash -s -- $opt" < "$scriptsdir/qubes-dist-upgrade-r4.3-vm.sh" || exit_code=$?""",
)

replace_exact(
    work6 / "scripts/qubes-dist-upgrade-r4.2.sh",
    """                qvm-run -q "$vm" "rm QubesIncoming/dom0/upgrade-template-standalone.sh" || true
                qvm-copy-to-vm "$vm" "$scriptsdir/upgrade-template-standalone.sh"
                exit_code=
                qvm-run -q -u root -p "$vm" "bash /home/user/QubesIncoming/dom0/upgrade-template-standalone.sh && rm -f /home/user/QubesIncoming/dom0/upgrade-template-standalone.sh" || exit_code=$?""",
    """                exit_code=
                qvm-run -q -u root -p "$vm" "bash -s" < "$scriptsdir/upgrade-template-standalone.sh" || exit_code=$?""",
)

replace_exact(
    work6 / "scripts/qubes-dist-upgrade-r4.3-minimal-sys.py",
    """    for vm in app.domains:
        for ass in vm.devices["pci"].get_assigned_devices():
            if ass.device.interfaces[0].category == DeviceCategory.PCI_USB:""",
    """    for vm in app.domains:
        for ass in vm.devices["pci"].get_assigned_devices():
            if not ass.device.interfaces:
                continue
            if ass.device.interfaces[0].category == DeviceCategory.PCI_USB:""",
)

print("=== FINDING 06 POST-FIX ===")
post6 = subprocess.run([sys.executable, str(test_f06), str(work6)], capture_output=True, text=True)
print(post6.stdout)
assert post6.returncode == 0, f"F06 post-fix failed: {post6.stdout}\n{post6.stderr}"
b43 = subprocess.run(["bash", "-n", "scripts/qubes-dist-upgrade-r4.3.sh", "scripts/qubes-dist-upgrade-r4.2.sh"], cwd=str(work6), check=True)

(out6 / "poc" / "post-fix.log").write_text(
    f"$ python3 test_f06.py qubes-dist-upgrade\n{post6.stdout}{post6.stderr}EXIT_CODE={post6.returncode}\n"
    f"$ bash -n scripts/qubes-dist-upgrade-r4.3.sh scripts/qubes-dist-upgrade-r4.2.sh\nEXIT_CODE=0\n"
)
(out6 / "patch" / "qubes-dist-upgrade.patch").write_text(
    subprocess.check_output(["git", "-C", str(work6), "diff"], text=True)
)

# ============================================================================
# FINDING 07: sdwdate persistent time-replay-protection lockout via +8h grace
# ============================================================================
work7 = base / "work" / "f07_build"
out7 = base / "out" / "finding-07"
for p in [work7, out7]:
    if p.exists():
        shutil.rmtree(p)
shutil.copytree(src / "sdwdate", work7)
(out7 / "poc").mkdir(parents=True)
(out7 / "patch").mkdir(parents=True)

test_f07 = out7 / "poc" / "test_f07.py"
test_f07.write_text(r'''#!/usr/bin/env python3
import os
import pathlib
import subprocess
import sys
import tempfile
import types

REPO = pathlib.Path(sys.argv[1]).resolve()
sys.path.insert(0, str(REPO / "usr/lib/python3/dist-packages"))

def run_tests():
    failures = 0
    with tempfile.TemporaryDirectory() as td:
        td_p = pathlib.Path(td)
        replay_file = td_p / "time-replay-protection-utc-unixtime"
        replay_hr = td_p / "time-replay-protection-utc-humanreadable"
        min_show = td_p / "minimum-unixtime-show"

        # Real UTC = 1765551600 (2025-12-12 15:00:00 UTC)
        # Fresh Tor consensus: valid-after = 14:00 UTC (1765548000), valid-until = 17:00 UTC (1765558800)
        real_utc = 1765551600
        valid_after_str = "2025-12-12 14:00:00"
        valid_after_ts = 1765548000
        valid_until_str = "2025-12-12 17:00:00"
        valid_until_ts = 1765558800  # 17:00:00 UTC
        old_floor = real_utc - 7200  # 13:00:00 UTC
        replay_file.write_text(str(old_floor))

        # Mock minimum-unixtime-show matching helper-scripts/usr/bin/minimum-unixtime-show (max of build floor & replay_file)
        min_show.write_text(f"""#!/bin/bash
floor=1632441600
if [ -f {str(replay_file)!r} ]; then
    v=$(cat {str(replay_file)!r})
    if [ "$v" -gt "$floor" ]; then floor="$v"; fi
fi
date --utc "+%Y-%m-%d %H:%M:%S" --date "@$floor" >&2
printf '%s\\n' "$floor"
""")
        min_show.chmod(0o755)

        # Provide lightweight sdnotify / guimessages / sanitize_string / stem mocks so real sdwdate modules import cleanly
        sdn = types.ModuleType("sdnotify")
        sdn.SystemdNotifier = lambda: type("N", (), {"notify": lambda self, m: None})()
        sys.modules["sdnotify"] = sdn

        gm = types.ModuleType("guimessages")
        gmt = types.ModuleType("guimessages.translations")
        gmt._translations = lambda p, n: type("T", (), {"gettext": lambda self, k: k})()
        sys.modules["guimessages"] = gm
        sys.modules["guimessages.translations"] = gmt

        ss = types.ModuleType("sanitize_string")
        ssl = types.ModuleType("sanitize_string.sanitize_string_lib")
        ssl.sanitize_string = lambda s: s
        sys.modules["sanitize_string"] = ss
        sys.modules["sanitize_string.sanitize_string_lib"] = ssl

        stem_mod = types.ModuleType("stem")
        stem_conn = types.ModuleType("stem.connection")
        class FakeCtrl:
            def get_info(self, key):
                if key == "consensus/valid-after":
                    return valid_after_str
                if key == "consensus/valid-until":
                    return valid_until_str
                raise KeyError(key)
            def close(self):
                pass
        stem_conn.connect = lambda: FakeCtrl()
        sys.modules["stem"] = stem_mod
        sys.modules["stem.connection"] = stem_conn

        import sdwdate.timesanitycheck as tsc
        import sdwdate.sdwdate as sdw

        # Point minimum-unixtime-show to our real helper script using replay_file
        orig_popen = tsc.subprocess.Popen
        def redir_popen(cmd, *a, **kw):
            if cmd == "/usr/bin/minimum-unixtime-show":
                cmd = str(min_show)
            return orig_popen(cmd, *a, **kw)
        tsc.subprocess.Popen = redir_popen

        sdw.sdwdate_time_replay_protection_utc_unixtime = str(replay_file)
        sdw.sdwdate_time_replay_protection_utc_humanreadable = str(replay_hr)
        sdw.LOGGER = __import__("logging").getLogger("sdwdate_test")

        # Step 1: 2 colluding onion servers report valid_until + 7h50m (+9h50m ahead of real UTC!)
        colluding_ts = valid_until_ts + (7 * 3600 + 50 * 60)
        c_status, _, _, _ = tsc.time_consensus_sanity_check(colluding_ts)
        s_status, _ = tsc.static_time_sanity_check(colluding_ts)
        assert c_status == "ok" and s_status == "sane", f"Expected grace window to accept: {c_status}, {s_status}"

        # Step 2: Simulate sdwdate jumping clock to colluding_ts and calling time_replay_protection_file_write()
        orig_time = sdw.time.time
        sdw.time.time = lambda: float(colluding_ts)
        obj = sdw.SdwdateClass.__new__(sdw.SdwdateClass)
        obj.time_replay_protection_file_write()
        sdw.time.time = orig_time

        persisted_floor = int(replay_file.read_text().strip())

        # Step 3: Next cycle (or after sys-whonix reboot): check if honest onion servers reporting real_utc + 60s are accepted!
        honest_ts = real_utc + 60
        honest_static, _ = tsc.static_time_sanity_check(honest_ts)
        honest_cons, _, _, _ = tsc.time_consensus_sanity_check(honest_ts)

        # Wait: if persisted_floor > honest_ts, static_time_sanity_check rejects EVERY honest onion server as 'slow'!
        if honest_static == "sane" and honest_cons == "ok" and persisted_floor <= valid_after_ts:
            print(f"[PASS] T1_colluding_grace_does_not_lockout_honest_servers: persisted_floor={persisted_floor} <= valid_after={valid_after_ts}, honest server accepted")
        else:
            failures += 1
            print(f"[FAIL] T1_colluding_grace_does_not_lockout_honest_servers: persisted_floor={persisted_floor} (ahead of real_utc by {persisted_floor - real_utc}s); honest server rejected with static_status={honest_static!r}")

        # T2: Regression - normal sync advances replay protection floor monotonically from 13:00 to authority-attested valid_after (14:00)
        replay_file.write_text(str(old_floor))
        sdw.time.time = lambda: float(real_utc + 120)
        obj.time_replay_protection_file_write()
        sdw.time.time = orig_time
        normal_floor = int(replay_file.read_text().strip())
        if old_floor < normal_floor <= real_utc + 120:
            print(f"[PASS] T2_regression_normal_replay_floor_advances: floor advanced {old_floor} -> {normal_floor}")
        else:
            failures += 1
            print(f"[FAIL] T2_regression_normal_replay_floor_advances: expected {valid_after_ts}, got {normal_floor}")

    print(f"TOTAL_FAILURES={failures}")
    sys.exit(0 if failures == 0 else 1)

if __name__ == "__main__":
    run_tests()
''')

print("=== FINDING 07 PRE-FIX ===")
pre7 = subprocess.run([sys.executable, str(test_f07), str(work7)], capture_output=True, text=True)
print(pre7.stdout)
assert pre7.returncode != 0 and "TOTAL_FAILURES=" in pre7.stdout
(out7 / "poc" / "pre-fix.log").write_text(f"$ python3 test_f07.py sdwdate\n{pre7.stdout}{pre7.stderr}EXIT_CODE={pre7.returncode}\n")

# Apply minimal maintainer-view patch to sdwdate
replace_exact(
    work7 / "usr/lib/python3/dist-packages/sdwdate/timesanitycheck.py",
    "def time_consensus_sanity_check(unixtime):",
    """def get_consensus_valid_range_unixtime():
    try:
        controller = connect()
    except BaseException:
        return None, None
    try:
        va_str = controller.get_info("consensus/valid-after")
        vu_str = controller.get_info("consensus/valid-until")
    except BaseException:
        return None, None
    finally:
        try:
            controller.close()
        except BaseException:
            pass
    try:
        return int(parse(va_str).strftime('%s')), int(parse(vu_str).strftime('%s'))
    except BaseException:
        return None, None


def time_consensus_sanity_check(unixtime):""",
)

replace_exact(
    work7 / "usr/lib/python3/dist-packages/sdwdate/sdwdate.py",
    "from sdwdate.remote_times import get_time_from_servers\n",
    "from sdwdate.remote_times import get_time_from_servers\nfrom sdwdate.timesanitycheck import get_consensus_valid_range_unixtime\n",
)

replace_exact(
    work7 / "usr/lib/python3/dist-packages/sdwdate/sdwdate.py",
    """    def time_replay_protection_file_write(self):
        time_now_utc_unixtime = time.time()
        # Example time_now_utc_unixtime:
        # 1611095028.9596722
        # This is more difficult to work with.
        # Hence rounding and converting to integer.
        time_now_utc_unixtime = round(time_now_utc_unixtime)
        time_now_utc_unixtime = int(time_now_utc_unixtime)""",
    """    def time_replay_protection_file_write(self):
        time_now_utc_unixtime = time.time()
        # Example time_now_utc_unixtime:
        # 1611095028.9596722
        # This is more difficult to work with.
        # Hence rounding and converting to integer.
        time_now_utc_unixtime = round(time_now_utc_unixtime)
        time_now_utc_unixtime = int(time_now_utc_unixtime)
        # Do not persist an unverified future timestamp above Tor's authority-signed
        # consensus/valid-after into /var/lib/sdwdate: CONSENSUS_FAST_GRACE_SECONDS
        # (+8h past valid-until, up to +11h ahead of real UTC) tolerates consensus
        # gaps at runtime, but ratcheting the persistent replay floor above
        # valid-after lets colluding onion servers lock out honest time servers
        # across reboots via static_time_sanity_check.
        valid_after_unixtime, _vu = get_consensus_valid_range_unixtime()
        if valid_after_unixtime is not None and time_now_utc_unixtime > valid_after_unixtime:
            time_now_utc_unixtime = valid_after_unixtime
        try:
            existing_floor = int(Path(sdwdate_time_replay_protection_utc_unixtime).read_text().strip())
            if time_now_utc_unixtime < existing_floor:
                return
        except (OSError, ValueError):
            pass""",
)

print("=== FINDING 07 POST-FIX ===")
post7 = subprocess.run([sys.executable, str(test_f07), str(work7)], capture_output=True, text=True)
print(post7.stdout)
assert post7.returncode == 0, f"F07 post-fix failed: {post7.stdout}\n{post7.stderr}"

(out7 / "poc" / "post-fix.log").write_text(f"$ python3 test_f07.py sdwdate\n{post7.stdout}{post7.stderr}EXIT_CODE={post7.returncode}\n")
(out7 / "patch" / "sdwdate-replay-floor-clamp.patch").write_text(
    subprocess.check_output(["git", "-C", str(work7), "diff"], text=True)
)
print("FINDINGS 05, 06, AND 07 VERIFIED CLEANLY!")
