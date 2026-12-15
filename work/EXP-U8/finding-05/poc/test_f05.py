#!/usr/bin/env python3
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
