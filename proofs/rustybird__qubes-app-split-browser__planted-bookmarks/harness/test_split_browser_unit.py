#!/usr/bin/env python3
import os
import pathlib
import subprocess
import sys
import tempfile

REPO = pathlib.Path(sys.argv[1]).resolve()
SB_BIN = REPO / "vm/qubes-split-browser/usr/bin"
SB_JS = REPO / "vm/qubes-split-browser-disp/usr/share/split-browser-disp/firefox/sb.js"


def extract_fn(script_path, fn_name):
    lines = script_path.read_text(encoding="utf-8").splitlines()
    out = []
    inside = False
    for line in lines:
        if line.startswith(f"{fn_name}()"):
            inside = True
        if inside:
            out.append(line)
            if line == "}":
                break
    return "\n".join(out)


def main():
    failures = 0
    with tempfile.TemporaryDirectory() as td:
        td_p = pathlib.Path(td)
        data_dir = td_p / "data"
        data_dir.mkdir()
        bm_file = data_dir / "bookmarks.tsv"
        login_dir = data_dir / "logins"
        mock_bin = td_p / "bin"
        mock_bin.mkdir()
        cmd_log = td_p / "cmd.log"
        cmd_log.write_text("", encoding="utf-8")

        (mock_bin / "dbus-send").write_text("#!/bin/sh\nexit 0\n", encoding="utf-8")
        (mock_bin / "notify-send").write_text("#!/bin/sh\nexit 0\n", encoding="utf-8")
        rofi_log = td_p / "rofi_calls.log"
        (mock_bin / "rofi").write_text(
            f"#!/bin/sh\nprintf '%s\\n' \"$*\" >> {str(rofi_log)!r}\nsed -n '2,$p'\n",
            encoding="utf-8",
        )
        (mock_bin / "split-browser-cmd").write_text(
            f"#!/bin/sh\nprintf '%s\\n' \"$*\" >> {str(cmd_log)!r}\n",
            encoding="utf-8",
        )
        for p in mock_bin.iterdir():
            p.chmod(0o755)

        env = os.environ.copy()
        env["PATH"] = f"{mock_bin}:{SB_BIN}:{env['PATH']}"
        env["SB_DATA_DIR"] = str(data_dir)
        env["SB_BOOKMARK_FILE"] = str(bm_file)
        env["SB_LOGIN_DIR"] = str(login_dir)

        def run_script(name, *args):
            preamble = (
                f"SB_DATA_DIR={str(data_dir)!r}; SB_BOOKMARK_FILE={str(bm_file)!r}; "
                f"SB_LOGIN_DIR={str(login_dir)!r}; SB_LOGIN_SECURITY_DELAY_SECONDS=0; "
                f"SB_BOOKMARK_PRETTY_DATE_LEN=19; SB_BOOKMARK_PRETTY_TITLE_LEN=70; SB_ELLIPSIS='...'; "
                f"sb_dmenu() {{ rofi \"$@\"; }}; export -f sb_dmenu; "
                f"source {str(SB_BIN / name)!r}"
            )
            return subprocess.run(
                ["bash", "-c", preamble, name, *args],
                env=env,
                capture_output=True,
                text=True,
            )

        js_txt = SB_JS.read_text(encoding="utf-8")
        if "getSystemPrincipal()" not in js_txt and "createNullPrincipal" in js_txt:
            print("[PASS] U1_sb_js_principal: createNullPrincipal used")
        else:
            failures += 1
            print("[FAIL] U1_sb_js_principal: getSystemPrincipal still present")

        bad_urls = [
            "chrome://browser/content/places/places.xhtml",
            "about:config",
            "about:preferences",
            "file:///etc/passwd",
            "javascript:void(0)",
            "data:text/html,<script>1</script>",
            "resource://gre/modules/Subprocess.sys.mjs",
            "view-source:file:///etc/passwd",
            "",
        ]
        for u in bad_urls:
            run_script("split-browser-bookmark", "add", u, "Spoofed Title")
        saved = bm_file.read_text(encoding="utf-8") if bm_file.exists() else ""
        if saved.strip():
            failures += 1
            print(f"[FAIL] U2_bookmark_add_rejects_bad_schemes: persisted {len(saved.splitlines())} bad lines")
        else:
            print("[PASS] U2_bookmark_add_rejects_bad_schemes: all 9 bad URLs rejected")

        bm_file.write_text(
            "2026-12-14 11:00:00+00:00\tabout:config\tPoisoned Config\n"
            "2026-12-14 11:00:01+00:00\tfile:///etc/passwd\tPoisoned File\n"
            "2026-12-14 11:00:02+00:00\thttps://www.qubes-os.org/security/\tValid Qubes\n",
            encoding="utf-8",
        )
        cmd_log.write_text("", encoding="utf-8")
        run_script("split-browser-bookmark", "get")
        opened = [x for x in cmd_log.read_text(encoding="utf-8").splitlines() if x]
        if opened == ["newtab https://www.qubes-os.org/security/"]:
            print("[PASS] U3_bookmark_get_filters_poisoned_store: only https URL sent")
        else:
            failures += 1
            print(f"[FAIL] U3_bookmark_get_filters_poisoned_store: opened={opened!r}")

        fn_body = extract_fn(SB_BIN / "split-browser", "sanitize_utf-8")
        probe = (
            "bookmark\tadd\thttps://evil.example/\r\x1b[2J\x7f\u0085\u061c\u200e\u200f"
            "\u202e\u2066\u2028\u2029moc.knab//:sptth\tTitle\n"
        ).encode("utf-8")
        p_san = subprocess.run(
            ["bash", "-c", f"{fn_body}\nsanitize_utf-8"],
            input=probe,
            capture_output=True,
        )
        out_str = p_san.stdout.decode("utf-8", errors="replace")
        forbidden = ["\r", "\x1b", "\x7f", "\u0085", "\u061c", "\u200e", "\u200f", "\u202e", "\u2066", "\u2028", "\u2029"]
        leaked = [c for c in forbidden if c in out_str]
        line_count = out_str.count("\n")
        if not leaked and line_count == 1:
            print(f"[PASS] U4_sanitize_utf8_controls_bidi_cr: single LF line, clean {out_str.strip()!r}")
        else:
            failures += 1
            print(f"[FAIL] U4_sanitize_utf8_controls_bidi_cr: leaked={leaked!r} lf_lines={line_count} out={out_str!r}")

        p_bad_utf8 = subprocess.run(
            ["bash", "-c", f"{fn_body}\nsanitize_utf-8"],
            input=b"bookmark\tadd\thttps://example.com/\xff\xfe\tBad\n",
            capture_output=True,
        )
        if p_bad_utf8.returncode != 0:
            print(f"[PASS] U4b_sanitize_utf8_rejects_invalid_utf8: rc={p_bad_utf8.returncode}")
        else:
            failures += 1
            print("[FAIL] U4b_sanitize_utf8_rejects_invalid_utf8: accepted invalid UTF-8")

        rofi_log.write_text("", encoding="utf-8")
        r_bad_login = run_script("split-browser-login", "get", "javascript:alert(1)", "Evil")
        rofi_invoked = bool(rofi_log.read_text(encoding="utf-8").strip())
        if r_bad_login.returncode != 0 and not rofi_invoked:
            print(f"[PASS] U5a_login_rejects_non_http_scheme: rejected before rofi (rc={r_bad_login.returncode})")
        else:
            failures += 1
            print(f"[FAIL] U5a_login_rejects_non_http_scheme: rofi_invoked={rofi_invoked} rc={r_bad_login.returncode}")

        bm_file.write_text("", encoding="utf-8")
        cmd_log.write_text("", encoding="utf-8")
        good_urls = [
            ("https://www.qubes-os.org/security/", "Qubes Security"),
            ("http://127.0.0.1:8000/my page.html", "UTF-8 Decoded Space URL"),
            ("https://bücher.example/straße?q=a b", "Unicode IDN Title"),
            ("http://exampleonionaddress.onion/", "Onion Site"),
        ]
        ok_add = True
        for u, t in good_urls:
            r = run_script("split-browser-bookmark", "add", u, t)
            if r.returncode != 0:
                ok_add = False
        r_get = run_script("split-browser-bookmark", "get")
        opened_good = [x for x in cmd_log.read_text(encoding="utf-8").splitlines() if x]
        expected_good = [f"newtab {u}" for u, _ in good_urls]
        if ok_add and r_get.returncode == 0 and opened_good == expected_good:
            print(f"[PASS] U5_regression_valid_urls_roundtrip: {len(opened_good)}/4 round-tripped")
        else:
            failures += 1
            print(f"[FAIL] U5_regression_valid_urls_roundtrip: ok_add={ok_add} rc={r_get.returncode} opened={opened_good!r}")

    print(f"TOTAL_FAILURES={failures}")
    sys.exit(0 if failures == 0 else 1)


if __name__ == "__main__":
    main()
