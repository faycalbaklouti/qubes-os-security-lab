#!/usr/bin/env python3
import argparse
import subprocess
import sys
import time
from pathlib import Path

sys.path.insert(0, "/srv/e2e/u53")
import u53_e2e as u


WAIT_GBROWSER_JS = (
    "const w = Services.wm.getMostRecentWindow('navigator:browser');\n"
    "if (w && w.gBrowser && w.gBrowser.tabs && w.gBrowser.tabs.length > 0) {\n"
    "  return 'READY tabs=' + w.gBrowser.tabs.length + ' uri=' + w.gBrowser.selectedBrowser.currentURI.spec;\n"
    "}\n"
    "return 'NOT_READY';\n"
)


def wait_gbrowser(disp, timeout=240):
    u.qrun(disp, "cat > /tmp/wait_gb.js", inp=WAIT_GBROWSER_JS.encode())
    t0 = time.time()
    while time.time() - t0 < timeout:
        rc, out = u.qrun(disp, "timeout 60 python3 /tmp/mn.py /tmp/wait_gb.js", timeout=90)
        if rc == 0 and "READY " in out:
            u.LOG.log(f"gBrowser ready in {disp} after {int(time.time() - t0)}s: {out.strip()}")
            time.sleep(5)
            return True
        time.sleep(4)
    u.LOG.log(f"WARN gBrowser did not become ready in {disp}")
    return False


def rofi_wid_any():
    _, out = u.qrun(u.PERSIST, "DISPLAY=:0 xdotool search --onlyvisible --class rofi 2>/dev/null | tail -1")
    return out.strip() if out.strip().isdigit() else ""


def wait_rofi_any(timeout=60):
    t0 = time.time()
    while time.time() - t0 < timeout:
        wid = rofi_wid_any()
        if wid:
            time.sleep(1.5)
            _, name = u.qrun(u.PERSIST, f"DISPLAY=:0 xdotool getwindowname {wid} 2>/dev/null || true")
            u.LOG.log(f"rofi visible wid={wid} name={name.strip()!r} after {int(time.time() - t0)}s")
            return wid
        time.sleep(1)
    u.LOG.log("no rofi window appeared within timeout")
    return ""


def dump_matching_store(tag, needle):
    script = (
        f"p={u.BM_FILE!r}\n"
        f"needle={needle!r}\n"
        "data = open(p, 'rb').read().split(b'\\n')\n"
        "matches = [l for l in data if needle.encode() in l]\n"
        "print('TOTAL_LINES=%d MATCH_COUNT=%d' % (sum(1 for l in data if l), len(matches)))\n"
        "for l in matches:\n"
        "    print('RAW_BYTES:', repr(l))\n"
        "    print('DECODED  :', ascii(l.decode('utf-8', 'replace')))\n"
    )
    u.qrun(u.PERSIST, "cat > /tmp/dump_match.py", inp=script.encode())
    _, out = u.qrun(u.PERSIST, "python3 /tmp/dump_match.py")
    u.LOG.log(f"STORE_MATCH[{tag}]\n{out}")


def inject_raw_lines(disp, lines):
    payload = "".join(lines).encode("utf-8")
    u.LOG.log(f"INJECT_RAW: {len(lines)} lines, {len(payload)} bytes")
    for ln in lines:
        u.LOG.log("  " + ascii(ln))
    u.qlog(disp, "cat > /tmp/inj_raw && cat /tmp/inj_raw > /run/split-browser-disp/from-firefox; echo inject_rc=$?", inp=payload)
    time.sleep(6)


def launch_retry(dvm):
    try:
        return u.launch(dvm)
    except RuntimeError as e:
        _, out = u.qrun(u.PERSIST, "tail -n 20 ~/sb.log")
        u.LOG.log(f"LAUNCH_FAILED: {e}\nsb.log tail:\n{out}\nretrying once")
        u.stop(dvm)
        return u.launch(dvm)


def phase_utf8_fresh(arm, dvm):
    tag_prefix = {"stock": "U53-U8S", "patched": "U53-U8P", "revert": "U53-U8R"}[arm]
    url_tag = f"u8-{arm}"
    u.qrun(u.PERSIST, "rm -f ~/sb.log /tmp/rofi_get.log")
    u.set_utf8(True)
    a = launch_retry(dvm)
    u.versions(a)
    wait_gbrowser(a)

    items = [
        (f"{tag_prefix}1 Bank\x1b[31mLogin\rFAKE\u202e", f"https://evil.example/{url_tag}/moc.knab-ym//:sptth"),
        (f"{tag_prefix}2 Docs\u2028SecondLine\u061c\u200f", f"https://evil.example/{url_tag}/utf8-ctrl"),
    ]
    if arm == "patched":
        items.append((f"{tag_prefix}3 PrivConfig", f"about:config?{url_tag}"))
    u.inject(a, items)
    dump_matching_store(f"{arm}-utf8-fresh", url_tag)
    if arm == "patched":
        dump_matching_store(f"{arm}-utf8-priv-check", f"about:config?{url_tag}")

    u.disp_key(a, "alt+b")
    wid = wait_rofi_any(45)
    if wid:
        u.qlog(u.PERSIST, f"export DISPLAY=:0; xdotool windowfocus {wid}; sleep 0.3; xdotool type --delay 30 {tag_prefix}; echo typed_filter")
        time.sleep(2)
        u.shot(f"{arm}-utf8-fresh-chooser")
        u.rofi_escape(wid)

    if arm in ("stock", "patched"):
        u.LOG.log(f"Testing split-browser-login with javascript: URL on {arm}")
        inject_raw_lines(a, ["login\tget\tjavascript:alert(1)\tU53-BadLogin\tjavascript:alert(1)\tU53-BadLogin\n"])
        wid = wait_rofi_any(12 if arm == "patched" else 30)
        if wid:
            u.shot(f"{arm}-bad-login-rofi")
            u.rofi_escape(wid)
        else:
            u.LOG.log(f"BAD_LOGIN_NO_ROFI on {arm}")

    if arm == "patched":
        u.LOG.log("=== REGRESSION: real Ctrl-Shift-Return login chooser + autotype ===")
        u.qlog(
            u.PERSIST,
            "mkdir -p ~/.local/share/split-browser/logins/u53site/fields && cd ~/.local/share/split-browser/logins/u53site && "
            "printf '^http://127.0.0.1:8000/login.html\\n' > urls.txt && printf 'alice' > fields/01-user.txt && printf 's3cr3tpass' > fields/02-pass.txt && "
            "cat urls.txt",
        )
        u.newtab("http://127.0.0.1:8000/login.html")
        u.wait_title(a, "SB-LOGIN-PAGE", timeout=60)
        time.sleep(2)
        u.disp_key(a, "ctrl+shift+Return")
        wid = wait_rofi_any(45)
        if wid:
            u.shot("patched-login-chooser")
            u.rofi_select(wid, "u53site")
            time.sleep(6)
            u.qlog(a, "cat /tmp/www/login_submit.log 2>&1 || echo NO_LOGIN_SUBMIT")
            u.shot("patched-login-submitted")
        else:
            u.LOG.log("WARN login rofi did not appear")

    u.sb_log_tail(f"{arm}-utf8-fresh")
    u.stop(dvm)
    u.set_utf8(False)


def phase_principal_clean(label, dvm):
    u.qrun(u.PERSIST, "rm -f ~/sb.log")
    a = launch_retry(dvm)
    u.versions(a)
    wait_gbrowser(a)
    u.LOG.log(f"CLEAN NEWTAB ARM ({label}): sending 13 PRIV_ITEMS + 2 LOCAL_OK after gBrowser ready")
    for _, url in u.PRIV_ITEMS:
        u.newtab(url)
    for url in u.LOCAL_OK:
        u.newtab(url)
    time.sleep(15)
    u.tabs(a, label)
    u.js_check(a)
    u.shot(label)
    u.sb_log_tail(label)
    u.stop(dvm)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("phase")
    ap.add_argument("--dvm", default="e2e-exp-u53-dvm")
    args = ap.parse_args()
    u.LOG = u.Logger(u.OUT_DIR / f"{args.phase}.log")
    _, boot = u.dom0("cat /proc/sys/kernel/random/boot_id", quiet=True)
    _, host = u.dom0("hostname; rpm -q qubes-core-dom0 qubes-gui-daemon xen-hypervisor | tr '\\n' ' '", quiet=True)
    u.LOG.log(f"=== PHASE {args.phase} dvm={args.dvm} persist={u.PERSIST} lab=u53 (aws3, nested Qubes OS 4.3.2, KSM on at L0) dom0_boot_id={boot} dom0={host} ===")
    if args.phase == "gap-stock-utf8":
        phase_utf8_fresh("stock", args.dvm)
    elif args.phase == "gap-patched-utf8":
        phase_utf8_fresh("patched", args.dvm)
    elif args.phase == "gap-revert-utf8":
        phase_utf8_fresh("revert", args.dvm)
    elif args.phase in ("gap-tb-patched-clean", "gap-esr-patched-clean"):
        phase_principal_clean(args.phase, args.dvm)
    else:
        raise SystemExit(f"unknown phase {args.phase}")
    u.LOG.log(f"=== PHASE {args.phase} DONE ===")


if __name__ == "__main__":
    main()
