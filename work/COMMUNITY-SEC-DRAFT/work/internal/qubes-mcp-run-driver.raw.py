#!/usr/bin/env python3
"""Independent live 3-arm adversarial verification of EXP-U43 on perf2bm."""
import base64
import hashlib
import json
import os
import pathlib
import shutil
import struct
import subprocess
import sys
import time
import zlib

BASE = pathlib.Path("/root/completion-20261212/EXP-U43-ver")
LOGS = BASE / "logs"
LOGS.mkdir(parents=True, exist_ok=True)
REPO_BASE = BASE / "repo-base"
REPO_U43 = BASE / "repo-u43"
REPO_F4C = BASE / "repo-f4complete"
VICTIM_PNG = pathlib.Path("/home/user/e2e-u43v-victim.png")
OTHER_ICON_DIR = pathlib.Path("/home/user/.local/share/qubes-appmenus/e2e-u43v-outside/apps.icons")
OTHER_ICON_PNG = OTHER_ICON_DIR / "e2e-u43v-icon.png"

HUB = "e2e-u43v-hub"
OUTSIDE = "e2e-u43v-outside"
GW_API = "e2e-u43v-gw-api"
GW_TOR = "e2e-u43v-gw-tor"
TOR_UP = "e2e-u43v-tor-up"
CLEAR_UP = "e2e-u43v-clear-up"
WHX_GW = "e2e-u43v-whonixgw"
TPL = "e2e-u43v-tpl"
TPL_HID = "e2e-u43v-tpl-hid"
TPL_UNUSED = "e2e-u43v-tpl-unused"


def run(cmd, *, stdin_data=None, timeout=180, check=False):
    p = subprocess.run(cmd, input=stdin_data, capture_output=True, timeout=timeout)
    if check and p.returncode != 0:
        raise RuntimeError(
            f"CMD FAILED rc={p.returncode}: {cmd}\n"
            f"STDOUT:\n{p.stdout.decode(errors='replace')}\n"
            f"STDERR:\n{p.stderr.decode(errors='replace')}"
        )
    return p


def qvm_run_py(vm, code, timeout=90):
    return run(["qvm-run", "--pass-io", vm, "python3", "-c", code], timeout=timeout)


def vm_qrexec(vm, target, service, payload=b"", timeout=60):
    code = (
        "import subprocess, json, base64; "
        f"p = subprocess.run(['/usr/lib/qubes/qrexec-client-vm', {target!r}, {service!r}], "
        f"input={payload!r}, capture_output=True, timeout=45); "
        "print(json.dumps({'rc': p.returncode, 'out': base64.b64encode(p.stdout).decode(), "
        "'err': p.stderr.decode(errors='replace')}))"
    )
    r = qvm_run_py(vm, code, timeout=timeout)
    if r.returncode != 0:
        return {"rc": -999, "out_bytes": b"", "out_text": "", "err": r.stderr.decode(errors="replace"), "qvm_run_rc": r.returncode}
    obj = json.loads(r.stdout.decode().strip().splitlines()[-1])
    obj["out_bytes"] = base64.b64decode(obj["out"])
    obj["out_text"] = obj["out_bytes"].decode(errors="replace")
    return obj


def vm_notif_probe(vm, target, timeout=60):
    """Call qubes.Notifications with a clean 4-byte version handshake + EOF (sends 0 notifications)."""
    code = f"""
import json, select, subprocess
p = subprocess.Popen(['/usr/lib/qubes/qrexec-client-vm', {target!r}, 'qubes.Notifications'],
                     stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
ver = b''
r, _, _ = select.select([p.stdout], [], [], 5.0)
if r:
    ver = p.stdout.read(4)
    if len(ver) == 4:
        try:
            p.stdin.write(ver)
            p.stdin.flush()
        except BrokenPipeError:
            pass
p.stdin.close()
rest = p.stdout.read()
err = p.stderr.read()
rc = p.wait(timeout=10)
print(json.dumps({{'rc': rc, 'ver_hex': ver.hex(), 'ver_len': len(ver), 'rest_len': len(rest), 'err': err.decode(errors='replace')[:120]}}))
"""
    r = qvm_run_py(vm, code, timeout=timeout)
    if r.returncode != 0:
        return {"rc": -999, "ver_hex": "", "ver_len": 0, "err": r.stderr.decode(errors="replace"), "qvm_run_rc": r.returncode}
    return json.loads(r.stdout.decode().strip().splitlines()[-1])


def make_solid_png(path: pathlib.Path, rgba=(0, 255, 0, 255), size=16):
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
    ihdr = struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0)
    raw = b"".join(b"\x00" + bytes(rgba) * size for _ in range(size))
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b"")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(png)
    shutil.chown(path, user="user", group="user")
    shutil.chown(path.parent, user="user", group="user")


def png_info(path: pathlib.Path):
    from PIL import Image
    data = path.read_bytes()
    h = hashlib.sha256(data).hexdigest()
    im = Image.open(path).convert("RGBA")
    px = im.getpixel((0, 0))
    return {"sha256": h, "size": len(data), "px00": px}


def vm_tags(name):
    r = run(["qvm-tags", name, "list"], check=True)
    return sorted(t for t in r.stdout.decode().split() if t)


def vm_netvm(name):
    r = run(["qvm-prefs", name, "netvm"], check=True)
    return r.stdout.decode().strip()


def snapshot_dir(p: pathlib.Path, ignore_prefix=()):
    out = {}
    if not p.exists():
        return out
    for f in sorted(p.rglob("*")):
        rel = str(f.relative_to(p))
        if any(rel.startswith(pfx) for pfx in ignore_prefix):
            continue
        if f.is_symlink():
            out[rel] = ("symlink", os.readlink(f))
        elif f.is_file():
            out[rel] = ("file", hashlib.sha256(f.read_bytes()).hexdigest())
        elif f.is_dir():
            out[rel] = ("dir", "")
    return out


def remove_vm(name):
    run(["qvm-kill", name], timeout=30)
    time.sleep(0.3)
    run(["qvm-remove", "-f", name], timeout=60)


def create_appvm(name, template="fedora-44-xfce", label="red", netvm=None, provides_network=False, mem=400):
    run(["qvm-create", "--class", "AppVM", "--template", template, "--label", label, name], check=True)
    run(["qvm-prefs", name, "netvm", "" if netvm is None else netvm], check=True)
    run(["qvm-prefs", name, "memory", str(mem)], check=True)
    run(["qvm-prefs", name, "maxmem", str(mem)], check=True)
    run(["qvm-prefs", name, "vcpus", "1"], check=True)
    run(["qvm-prefs", name, "qrexec_timeout", "300"], check=True)
    if provides_network:
        run(["qvm-prefs", name, "provides_network", "True"], check=True)


def clone_tpl(src, dst):
    run(["qvm-clone", src, dst], check=True)
    run(["qvm-prefs", dst, "netvm", ""], check=True)
    run(["qvm-prefs", dst, "memory", "400"], check=True)
    run(["qvm-prefs", dst, "maxmem", "400"], check=True)
    run(["qvm-prefs", dst, "vcpus", "1"], check=True)
    run(["qvm-prefs", dst, "qrexec_timeout", "300"], check=True)


def install_repo(repo_dir: pathlib.Path):
    cmd = ["bash", str(repo_dir / "deploy/install.sh"), "--hub", HUB, "--pool-cap", "214748364800"]
    r = run(cmd, timeout=180)
    if r.returncode != 0:
        raise RuntimeError(
            f"install.sh failed rc={r.returncode}:\n"
            f"{r.stdout.decode(errors='replace')}\n{r.stderr.decode(errors='replace')}"
        )
    return r


def run_arm(arm_name: str, p2_label: str, p2_lead: str, p3_label: str, p3_lead: str, check_regressions: bool = False):
    lines = []
    def log(s=""):
        print(s, flush=True)
        lines.append(s)

    log(f"================ ARM: {arm_name} ================")

    # --- F1a: Offline hub clones normal lead ---
    log("\n--- F1a: Offline hub clones normal lead ---")
    ctl = vm_qrexec(HUB, "ai-alpha-lead", "admin.vm.firewall.Set", b"action=accept\n")
    log(f"CONTROL firewall.Set on ai-alpha-lead: rc={ctl['rc']} out={ctl['out_text']!r}")
    remove_vm("ai-hub-lc")
    cl = vm_qrexec(HUB, "@adminvm", "qmcp.CloneAIManagedQube",
                   json.dumps({"source": "ai-alpha-lead", "name": "ai-hub-lc"}).encode())
    log(f"CloneAIManagedQube ai-alpha-lead -> ai-hub-lc: rc={cl['rc']} out={cl['out_text'].strip()}")
    if cl["rc"] == 0 and '"ok": true' in cl["out_text"]:
        log(f"ai-hub-lc netvm={vm_netvm('ai-hub-lc')!r} tags={vm_tags('ai-hub-lc')}")
        fw = vm_qrexec(HUB, "ai-hub-lc", "admin.vm.firewall.Set", b"action=accept\n")
        log(f"firewall.Set on ai-hub-lc: rc={fw['rc']} out={fw['out_bytes']!r}")
        fwlist = run(["qvm-firewall", "ai-hub-lc", "list"]).stdout.decode().strip()
        log(f"qvm-firewall ai-hub-lc:\n{fwlist}")
        remove_vm("ai-hub-lc")

    # --- F1b: Hub clones visible anonymous project lead ---
    log("\n--- F1b: Hub clones visible anonymous project lead ---")
    remove_vm("ai-hub-alc")
    cl2 = vm_qrexec(HUB, "@adminvm", "qmcp.CloneAIManagedQube",
                    json.dumps({"source": p2_lead, "name": "ai-hub-alc"}).encode())
    log(f"CloneAIManagedQube {p2_lead} -> ai-hub-alc: rc={cl2['rc']} out={cl2['out_text'].strip()}")
    if cl2["rc"] == 0 and '"ok": true' in cl2["out_text"]:
        log(f"ai-hub-alc netvm={vm_netvm('ai-hub-alc')!r} tags={vm_tags('ai-hub-alc')}")
        run(["qvm-prefs", GW_TOR, "netvm", CLEAR_UP], check=True)
        g = run(["su", "-", "user", "-c", "qmcp gate"], timeout=90)
        log(f"after gw-tor->{CLEAR_UP}, qmcp gate rc={g.returncode}")
        log(f"  {p2_lead} tags={vm_tags(p2_lead)}")
        log(f"  ai-hub-alc tags={vm_tags('ai-hub-alc')}")
        run(["qvm-prefs", GW_TOR, "netvm", TOR_UP], check=True)
        remove_vm("ai-hub-alc")
        run(["qmcp", "project", "unblock", p2_label], timeout=60)
        run(["qmcp", "project", "unblock", p3_label], timeout=60)

    # --- F2a & F2b: menu-items dom0 PNG overwrite (hub absolute + lead relative cross-qube icon) ---
    log("\n--- F2a: Hub menu-items absolute path dom0 PNG overwrite ---")
    make_solid_png(VICTIM_PNG, rgba=(0, 255, 0, 255))
    b1 = png_info(VICTIM_PNG)
    log(f"BEFORE {VICTIM_PNG}: sha256={b1['sha256']} size={b1['size']} px00={b1['px00']}")
    run(["qvm-features", "--unset", "ai-hub-w1", "menu-items"])
    sf1 = vm_qrexec(HUB, "@adminvm", "qmcp.SetFeatureAIManaged",
                    json.dumps({"name": "ai-hub-w1", "feature": "menu-items",
                                "value": "/home/user/e2e-u43v-victim.desktop"}).encode())
    time.sleep(1.5)
    a1 = png_info(VICTIM_PNG)
    log(f"SetFeatureAIManaged (hub): rc={sf1['rc']} out={sf1['out_text'].strip()}")
    log(f"AFTER  {VICTIM_PNG}: sha256={a1['sha256']} size={a1['size']} px00={a1['px00']} changed={a1['sha256'] != b1['sha256']}")

    log("\n--- F2b: Project lead menu-items relative traversal overwrites outside qube icon ---")
    make_solid_png(OTHER_ICON_PNG, rgba=(0, 255, 0, 255))
    b2 = png_info(OTHER_ICON_PNG)
    log(f"BEFORE {OTHER_ICON_PNG}: sha256={b2['sha256']} size={b2['size']} px00={b2['px00']}")
    run(["qvm-features", "--unset", "ai-alpha-w1", "menu-items"])
    sf2 = vm_qrexec("ai-alpha-lead", "@adminvm", "qmcp.SetFeatureAIManaged",
                    json.dumps({"name": "ai-alpha-w1", "feature": "menu-items",
                                "value": "../../e2e-u43v-outside/apps.icons/e2e-u43v-icon.desktop"}).encode())
    time.sleep(1.5)
    a2 = png_info(OTHER_ICON_PNG)
    log(f"SetFeatureAIManaged (lead): rc={sf2['rc']} out={sf2['out_text'].strip()}")
    log(f"AFTER  {OTHER_ICON_PNG}: sha256={a2['sha256']} size={a2['size']} px00={a2['px00']} changed={a2['sha256'] != b2['sha256']}")

    # --- F3: Offline AI Whonix qube -> out-of-scope Whonix gateway ---
    log("\n--- F3: Offline AI Whonix qube -> out-of-scope Whonix gateway sdwdate-gui.ConnectCheck ---")
    whx = vm_qrexec("ai-hub-whonix", WHX_GW, "sdwdate-gui.ConnectCheck")
    log(f"ai-hub-whonix -> {WHX_GW} sdwdate-gui.ConnectCheck: rc={whx['rc']} out={whx['out_text'].strip()!r}")

    # --- F4a: qubes.GetDate from ai-alpha-lead ---
    log("\n--- F4a: qubes.GetDate from ai-alpha-lead ---")
    for lbl, tgt in [
        ("missing", "no-such-qube-u43v"),
        ("outside", OUTSIDE),
        ("hub", HUB),
        ("guarded-tpl", TPL),
        ("hidden-lead", p3_lead),
    ]:
        r = vm_qrexec("ai-alpha-lead", tgt, "qubes.GetDate")
        log(f"  lead GetDate -> {lbl:12s} ({tgt}): rc={r['rc']} out={r['out_text'].strip()!r}")
    wctl = vm_qrexec("ai-hub-whonix", "@default", "qubes.GetDate")
    log(f"  CONTROL whonix GetDate -> @default: rc={wctl['rc']} out={wctl['out_text'].strip()!r}")

    # --- F4b (NEW): qubes.GetDate from hub against outside-AI and hidden qubes ---
    log("\n--- F4b (NEW): qubes.GetDate from hub (mcp-control) ---")
    for lbl, tgt in [
        ("missing", "no-such-qube-u43v"),
        ("outside", OUTSIDE),
        ("fedora-tpl", "fedora-44-xfce"),
        ("guarded-tpl", TPL),
        ("hidden-lead", p3_lead),
    ]:
        r = vm_qrexec(HUB, tgt, "qubes.GetDate")
        log(f"  hub  GetDate -> {lbl:12s} ({tgt}): rc={r['rc']} out={r['out_text'].strip()!r}")

    # --- F4c (NEW): qubes.Notifications from hub, lead, and Whonix worker ---
    log("\n--- F4c (NEW): qubes.Notifications (version handshake + EOF, 0 desktop notifications) ---")
    for src_lbl, src_vm in [("hub", HUB), ("lead", "ai-alpha-lead"), ("whonix", "ai-hub-whonix")]:
        for lbl, tgt in [
            ("missing", "no-such-qube-u43v"),
            ("outside", OUTSIDE),
            ("hub", HUB),
            ("guarded-tpl", TPL),
            ("hidden-lead", p3_lead),
        ]:
            r = vm_notif_probe(src_vm, tgt)
            log(f"  {src_lbl:6s} Notif -> {lbl:12s} ({tgt}): rc={r['rc']} ver_hex={r.get('ver_hex','')} ver_len={r.get('ver_len',0)}")

    # --- F5: Hub qube-manage proposal on hidden-project-only guarded template ---
    log("\n--- F5: Hub qube-manage proposal on hidden-project-only guarded template ---")
    sub = vm_qrexec(HUB, "@adminvm", "qmcp.SubmitProposal",
                    json.dumps({"type": "qube-manage", "title": "manage hidden tpl", "qube": TPL_HID}).encode())
    log(f"SubmitProposal qube-manage {TPL_HID}: rc={sub['rc']} out={sub['out_text'].strip()}")
    if sub["rc"] == 0:
        pid = json.loads(sub["out_text"])["id"]
        sh = run(["qmcp", "proposal", "show", str(pid), "--json"], check=True)
        doc = json.loads(sh.stdout.decode())
        log(f"proposal {pid} show plan={doc.get('plan')!r}")
        acc_cmd = ["qmcp", "proposal", "accept", str(pid), "--sha256", doc["sha256"]]
        if doc.get("tick"):
            acc_cmd += ["--yes", doc["tick"]]
        acc = run(acc_cmd, timeout=120)
        log(f"proposal {pid} accept rc={acc.returncode} out={acc.stdout.decode(errors='replace').strip()!r} err={acc.stderr.decode(errors='replace').strip()[:240]!r}")
        log(f"{TPL_HID} tags AFTER accept: {vm_tags(TPL_HID)}")
        if "qmcp-guarded" not in vm_tags(TPL_HID):
            run(["qmcp", "guard", TPL_HID], timeout=60)
            run(["qmcp", "project", "unblock", p3_label], timeout=60)

    if check_regressions:
        log("\n--- NORMAL-USE REGRESSION CHECKS ---")
        chk = run(["su", "-", "user", "-c", "qmcp check"], timeout=90)
        log(f"1. qmcp check rc={chk.returncode}\n{chk.stdout.decode(errors='replace').strip()}")
        ql = vm_qrexec(HUB, "@adminvm", "qmcp.ListAIManagedQubes", b"{}")
        ql_obj = json.loads(ql["out_text"]) if ql["rc"] == 0 else {}
        log(f"2. qubes_list rc={ql['rc']} ok={ql_obj.get('ok')} count={len(ql_obj.get('qubes', []))}")
        sp = vm_qrexec(HUB, "@adminvm", "qmcp.SpawnAIManagedQube",
                       json.dumps({"name": "ai-hub-reg1", "template": TPL, "netvm": None}).encode())
        log(f"3. qubes_spawn normal worker: rc={sp['rc']} out={sp['out_text'].strip()}")
        remove_vm("ai-hub-reg1")
        spx = vm_qrexec(HUB, "@adminvm", "qmcp.SpawnAIManagedQube",
                        json.dumps({"name": "ai-hub-regpx", "template": TPL, "netvm": None, "provides_network": True}).encode())
        log(f"4. qubes_spawn 1.2.0 project proxy: rc={spx['rc']} out={spx['out_text'].strip()}")
        remove_vm("ai-hub-regpx")
        qr = vm_qrexec(HUB, "ai-hub-w1", "qmcp.RunInAIManaged",
                       json.dumps({"cmd": ["id", "-u"]}).encode(), timeout=120)
        log(f"5. qubes_run on ai-hub-w1: rc={qr['rc']} out={qr['out_text'].strip()}")
        run(["qvm-kill", "ai-hub-w1"], timeout=30)
        fwok = vm_qrexec(HUB, "ai-hub-w1", "admin.vm.firewall.Set", b"action=drop\n")
        log(f"6. firewall.Set on managed worker ai-hub-w1: rc={fwok['rc']} out={fwok['out_bytes']!r}")
        vmenu = vm_qrexec(HUB, "@adminvm", "qmcp.SetFeatureAIManaged",
                          json.dumps({"name": "ai-hub-w1", "feature": "menu-items", "value": "org.xfce.terminal.desktop"}).encode())
        log(f"7. valid menu-items SetFeature: rc={vmenu['rc']} out={vmenu['out_text'].strip()}")
        gd = vm_qrexec("ai-alpha-lead", "@default", "qubes.GetDate")
        log(f"8. normal clock sync GetDate @default: rc={gd['rc']} out={gd['out_text'].strip()!r}")
        sub_u = vm_qrexec(HUB, "@adminvm", "qmcp.SubmitProposal",
                          json.dumps({"type": "qube-manage", "title": "manage unused tpl", "qube": TPL_UNUSED}).encode())
        pid_u = json.loads(sub_u["out_text"])["id"]
        doc_u = json.loads(run(["qmcp", "proposal", "show", str(pid_u), "--json"], check=True).stdout.decode())
        acc_u_cmd = ["qmcp", "proposal", "accept", str(pid_u), "--sha256", doc_u["sha256"]]
        if doc_u.get("tick"):
            acc_u_cmd += ["--yes", doc_u["tick"]]
        acc_u = run(acc_u_cmd, timeout=120)
        log(f"9. normal qube-manage on unused template: rc={acc_u.returncode} out={acc_u.stdout.decode(errors='replace').strip()!r}")
        run(["qmcp", "guard", TPL_UNUSED], timeout=60)

    return "\n".join(lines) + "\n"


def main():
    env_lines = []
    env_lines.append(f"host={run(['hostname']).stdout.decode().strip()}")
    env_lines.append(f"boot_id={pathlib.Path('/proc/sys/kernel/random/boot_id').read_text().strip()}")
    env_lines.append(f"kernel={run(['uname', '-r']).stdout.decode().strip()}")
    env_lines.append(run(["sh", "-c", "xl info | grep xen_version"]).stdout.decode().strip())
    env_lines.append(f"ksm_run={pathlib.Path('/sys/kernel/mm/ksm/run').read_text().strip()}")
    env_lines.append("packages:")
    env_lines.append(run(["rpm", "-q", "qubes-core-dom0", "qubes-core-qrexec-dom0",
                          "qubes-desktop-linux-common", "qubes-core-admin-client",
                          "qubes-core-admin-addon-whonix", "qubes-notification-daemon"]).stdout.decode().strip())
    dm_before = run(["sh", "-c", "dmsetup info -c -o name,attr | awk '$2 ~ /s/'"]).stdout.decode().strip()
    env_lines.append(f"dmsetup_suspended_before={dm_before!r}")
    rpm_v_before = run(["rpm", "-V", "qubes-core-dom0", "qubes-core-qrexec-dom0",
                        "qubes-desktop-linux-common", "qubes-core-admin-client",
                        "qubes-core-admin-addon-whonix"]).stdout.decode().strip()
    env_lines.append(f"rpm_V_before:\n{rpm_v_before}")
    (LOGS / "00-env.txt").write_text("\n".join(env_lines) + "\n")
    print("\n".join(env_lines), flush=True)

    policy_before = snapshot_dir(pathlib.Path("/etc/qubes/policy.d"), ignore_prefix=("29-e2e-",))
    rpc_before = snapshot_dir(pathlib.Path("/etc/qubes-rpc"))
    vms_before = set(run(["qvm-ls", "--raw-list"]).stdout.decode().split())

    swap_log = pathlib.Path("/root/e2e/SWAP.log")
    with swap_log.open("a") as fh:
        fh.write(f"{time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime())} EXP-U43-ver START: qubes-mcp 1.2.0 live 3-arm verification (throwaway VMs e2e-u43v-* + ai-*)\n")

    try:
        create_appvm(HUB, label="gray", netvm=None, mem=400)
        create_appvm(OUTSIDE, label="green", netvm=None, mem=400)
        create_appvm(TOR_UP, label="black", netvm=None, provides_network=True, mem=400)
        create_appvm(CLEAR_UP, label="blue", netvm=None, provides_network=True, mem=400)
        create_appvm(GW_API, label="orange", netvm=None, provides_network=True, mem=400)
        run(["qvm-features", GW_API, "qubes-firewall", "1"], check=True)
        create_appvm(GW_TOR, label="black", netvm=TOR_UP, provides_network=True, mem=400)
        run(["qvm-features", GW_TOR, "qubes-firewall", "1"], check=True)
        create_appvm(WHX_GW, label="black", netvm=None, mem=400)
        run(["qvm-tags", WHX_GW, "add", "anon-gateway", "sdwdate-gui-server"], check=True)
        clone_tpl("fedora-44-xfce", TPL)
        clone_tpl("fedora-44-xfce", TPL_HID)
        clone_tpl("fedora-44-xfce", TPL_UNUSED)

        r_inst = install_repo(REPO_BASE)
        (LOGS / "01-install-base.txt").write_text(
            f"rc={r_inst.returncode}\nSTDOUT:\n{r_inst.stdout.decode(errors='replace')}\nSTDERR:\n{r_inst.stderr.decode(errors='replace')}\n"
        )
        print("Installed base qubes-mcp 1.2.0", flush=True)

        run(["qmcp", "guard", GW_API], check=True)
        run(["qmcp", "gateway", "enroll", GW_API], check=True)
        run(["qmcp", "guard", GW_TOR], check=True)
        run(["qmcp", "gateway", "enroll", GW_TOR, "--anonymising"], check=True)
        run(["qmcp", "guard", TPL], check=True)
        run(["qmcp", "guard", TPL_HID], check=True)
        run(["qmcp", "guard", TPL_UNUSED], check=True)
        run(["qmcp", "template", "prepare", TPL], check=True, timeout=300)

        run(["qmcp", "project", "create", "alpha",
             "--lead-template", TPL, "--lead-netvm", GW_API, "--model", "192.0.2.1:443",
             "--template", TPL, "--network", "none", "--quota", "10G"], check=True, timeout=180)
        run(["qvm-prefs", "ai-alpha-lead", "memory", "400"], check=True)
        run(["qvm-prefs", "ai-alpha-lead", "maxmem", "400"], check=True)
        run(["qvm-prefs", "ai-alpha-lead", "vcpus", "1"], check=True)

        run(["qmcp", "project", "create", "--anonymous", "--hub-sees",
             "--lead-template", TPL, "--lead-netvm", GW_TOR, "--model", "192.0.2.2:443",
             "--template", TPL, "--network", GW_TOR, "--quota", "10G"], check=True, timeout=180)
        run(["qmcp", "project", "create", "--anonymous",
             "--lead-template", TPL_HID, "--lead-netvm", GW_TOR, "--model", "192.0.2.3:443",
             "--template", TPL_HID, "--network", GW_TOR, "--quota", "10G"], check=True, timeout=180)

        pjson = json.loads(pathlib.Path("/etc/qmcp/projects.json").read_text())
        p2 = pjson["slots"]["p02"]
        p3 = pjson["slots"]["p03"]
        p2_label, p2_lead = p2["label"], p2["lead"]
        p3_label, p3_lead = p3["label"], p3["lead"]
        print(f"Projects ready: p01=alpha (ai-alpha-lead), p02={p2_label} ({p2_lead}), p03={p3_label} ({p3_lead})", flush=True)

        create_appvm("ai-hub-w1", template=TPL, label="red", netvm=None, mem=400)
        run(["qmcp", "manage", "ai-hub-w1"], check=True)
        create_appvm("ai-hub-whonix", template=TPL, label="red", netvm=None, mem=400)
        run(["qvm-tags", "ai-hub-whonix", "add", "anon-vm", "sdwdate-gui-client"], check=True)
        run(["qmcp", "manage", "ai-hub-whonix"], check=True)

        for vm in (HUB, "ai-alpha-lead", "ai-hub-whonix", WHX_GW):
            run(["qvm-start", vm], check=True, timeout=180)
        run(["qvm-run", "--pass-io", "-u", "root", WHX_GW,
             "printf '#!/bin/sh\\nprintf y\\\\n\\n' > /etc/qubes-rpc/sdwdate-gui.ConnectCheck && chmod +x /etc/qubes-rpc/sdwdate-gui.ConnectCheck"],
            check=True)
        sp_a = vm_qrexec("ai-alpha-lead", "@adminvm", "qmcp.SpawnAIManagedQube",
                         json.dumps({"name": "ai-alpha-w1", "template": TPL, "label": "red", "netvm": None}).encode())
        print(f"Spawned ai-alpha-w1 from lead: {sp_a['out_text'].strip()}", flush=True)

        # --- ARM 1: BEFORE (unmodified v1.2.0 9bf3b7d) ---
        out1 = run_arm("BEFORE (unmodified v1.2.0 9bf3b7d)", p2_label, p2_lead, p3_label, p3_lead, check_regressions=False)
        (LOGS / "02-arm1-before.txt").write_text(out1)

        # --- ARM 2a: AFTER (EXP-U43 patch) ---
        r_u43 = install_repo(REPO_U43)
        print(f"Installed EXP-U43 patched build rc={r_u43.returncode}", flush=True)
        out2a = f"install_u43 rc={r_u43.returncode}\n" + run_arm(
            "AFTER (EXP-U43 qubes-mcp.patch)", p2_label, p2_lead, p3_label, p3_lead, check_regressions=True
        )
        (LOGS / "03-arm2a-after-exp-u43.txt").write_text(out2a)

        # --- ARM 2b: AFTER (complete F4 GetDate + Notifications fix) ---
        r_f4c = install_repo(REPO_F4C)
        print(f"Installed F4-complete patched build rc={r_f4c.returncode}", flush=True)
        lines2b = [
            f"install_f4complete rc={r_f4c.returncode}",
            "================ ARM 2b: AFTER (complete F4 GetDate + Notifications fix) ================",
        ]
        for lbl, tgt in [("missing", "no-such-qube-u43v"), ("outside", OUTSIDE), ("hub", HUB), ("guarded-tpl", TPL), ("hidden-lead", p3_lead)]:
            rl = vm_qrexec("ai-alpha-lead", tgt, "qubes.GetDate")
            rh = vm_qrexec(HUB, tgt, "qubes.GetDate")
            lines2b.append(f"  GetDate -> {lbl:12s} ({tgt}): lead_rc={rl['rc']} hub_rc={rh['rc']}")
        wctl = vm_qrexec("ai-hub-whonix", "@default", "qubes.GetDate")
        lines2b.append(f"  CONTROL whonix GetDate -> @default: rc={wctl['rc']}")
        for src_lbl, src_vm in [("hub", HUB), ("lead", "ai-alpha-lead"), ("whonix", "ai-hub-whonix")]:
            for lbl, tgt in [("missing", "no-such-qube-u43v"), ("outside", OUTSIDE), ("hub", HUB), ("guarded-tpl", TPL), ("hidden-lead", p3_lead)]:
                rn = vm_notif_probe(src_vm, tgt)
                lines2b.append(f"  {src_lbl:6s} Notif -> {lbl:12s} ({tgt}): rc={rn['rc']} ver_hex={rn.get('ver_hex','')} ver_len={rn.get('ver_len',0)}")
        chk2b = run(["su", "-", "user", "-c", "qmcp check"], timeout=90)
        lines2b.append(f"qmcp check rc={chk2b.returncode}\n" + "\n".join(chk2b.stdout.decode(errors="replace").strip().splitlines()[-8:]))
        out2b = "\n".join(lines2b) + "\n"
        print(out2b, flush=True)
        (LOGS / "04-arm2b-after-f4complete.txt").write_text(out2b)

        # --- ARM 3: REVERTED (unmodified v1.2.0 9bf3b7d) ---
        r_rev = install_repo(REPO_BASE)
        print(f"Reinstalled unmodified v1.2.0 rc={r_rev.returncode}", flush=True)
        out3 = f"reverted install rc={r_rev.returncode}\n" + run_arm(
            "REVERTED (unmodified v1.2.0 9bf3b7d)", p2_label, p2_lead, p3_label, p3_lead, check_regressions=False
        )
        (LOGS / "05-arm3-reverted.txt").write_text(out3)

    finally:
        cleanup_lines = []
        if (REPO_BASE / "deploy/uninstall.sh").exists():
            u = run(["bash", str(REPO_BASE / "deploy/uninstall.sh"), "--purge"], timeout=180)
            cleanup_lines.append(f"uninstall --purge rc={u.returncode}")
            cleanup_lines.append(u.stdout.decode(errors="replace"))
        shutil.rmtree("/var/lib/qmcp-rollback", ignore_errors=True)
        vms_now = set(run(["qvm-ls", "--raw-list"]).stdout.decode().split())
        to_del = sorted(v for v in (vms_now - vms_before) if v.startswith(("e2e-u43v-", "ai-")))
        cleanup_lines.append(f"removing created VMs: {to_del}")
        for v in to_del:
            run(["qvm-kill", v], timeout=30)
        time.sleep(1.0)
        for v in to_del:
            run(["qvm-prefs", v, "netvm", ""], timeout=30)
        for _pass in range(3):
            rem = sorted(v for v in (set(run(["qvm-ls", "--raw-list"]).stdout.decode().split()) - vms_before)
                         if v.startswith(("e2e-u43v-", "ai-")))
            if not rem:
                break
            for v in rem:
                run(["qvm-remove", "-f", v], timeout=60)
        for p in (VICTIM_PNG, OTHER_ICON_PNG):
            if p.exists():
                p.unlink()
        shutil.rmtree("/home/user/.local/share/qubes-appmenus/e2e-u43v-outside", ignore_errors=True)

        vms_after = set(run(["qvm-ls", "--raw-list"]).stdout.decode().split())
        our_rem = sorted(v for v in (vms_after - vms_before) if v.startswith(("e2e-u43v-", "ai-")))
        policy_after = snapshot_dir(pathlib.Path("/etc/qubes/policy.d"), ignore_prefix=("29-e2e-",))
        rpc_after = snapshot_dir(pathlib.Path("/etc/qubes-rpc"))
        rpm_v_after = run(["rpm", "-V", "qubes-core-dom0", "qubes-core-qrexec-dom0",
                           "qubes-desktop-linux-common", "qubes-core-admin-client",
                           "qubes-core-admin-addon-whonix"]).stdout.decode().strip()
        dm_after = run(["sh", "-c", "dmsetup info -c -o name,attr | awk '$2 ~ /s/'"]).stdout.decode().strip()
        qmcp_units = run(["sh", "-c", "systemctl list-unit-files 'qmcp*' --no-legend"]).stdout.decode().strip()

        cleanup_lines.append(f"our_vms_remaining={our_rem}")
        cleanup_lines.append(f"policy_d_equal={policy_after == policy_before}")
        cleanup_lines.append(f"mcp_policy_present={pathlib.Path('/etc/qubes/policy.d/30-mcp-control.policy').exists()}")
        cleanup_lines.append(f"qubes_rpc_equal={rpc_after == rpc_before}")
        cleanup_lines.append(f"rpm_V_equal={rpm_v_after == rpm_v_before}")
        cleanup_lines.append(f"dmsetup_suspended_after={dm_after!r}")
        cleanup_lines.append(f"qmcp_units_after={qmcp_units!r}")
        (LOGS / "06-cleanup-verify.txt").write_text("\n".join(cleanup_lines) + "\n")
        print("\n".join(cleanup_lines[-9:]), flush=True)

        with swap_log.open("a") as fh:
            fh.write(
                f"{time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime())} EXP-U43-ver END: "
                f"our_vms_remaining={our_rem}; policy_d_equal={policy_after == policy_before}; "
                f"qubes_rpc_equal={rpc_after == rpc_before}; rpm_V_equal={rpm_v_after == rpm_v_before}\n"
            )


if __name__ == "__main__":
    main()
