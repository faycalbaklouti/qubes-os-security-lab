#!/usr/bin/env python3
import json, os, re, shutil, socket, subprocess, sys, time

VMD = "/srv/e2e/u64/aem"
ROMS = "/srv/e2e/u64/roms"
LOGS = "/srv/e2e/u64/logs"

def qmp_send_text(text):
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(10)
    s.connect(f"{VMD}/qmp.sock")
    s.recv(4096)
    s.sendall(json.dumps({"execute": "qmp_capabilities"}).encode() + b"\n")
    s.recv(4096)
    shift_map = {"_": "minus", ":": "semicolon", "!": "1", "-": "minus", ".": "dot", "/": "slash"}
    for ch in text:
        if ch == "\n":
            keys = [{"type": "qcode", "data": "ret"}]
        elif ch == " ":
            keys = [{"type": "qcode", "data": "spc"}]
        elif ch in shift_map:
            keys = [{"type": "qcode", "data": shift_map[ch]}]
        elif ch.isupper():
            keys = [{"type": "qcode", "data": "shift"}, {"type": "qcode", "data": ch.lower()}]
        else:
            keys = [{"type": "qcode", "data": ch}]
        s.sendall(json.dumps({"execute": "send-key", "arguments": {"keys": keys}}).encode() + b"\n")
        s.recv(4096)
        time.sleep(0.06)
    s.close()

def hvc_exec(cmd, timeout=180):
    r = subprocess.run(
        ["python3", "/srv/e2e/scripts/dom0-exec.py", f"{VMD}/hvc1.sock", cmd, str(timeout)],
        capture_output=True, text=True, timeout=timeout + 15
    )
    return r.returncode, r.stdout, r.stderr

def vm_stop():
    subprocess.run(["/srv/e2e/u64/aem_vm.sh", "stop"], check=True)

def boot_and_unlock(rom, log_path, disk_path, tpmdir, extra_nic="", boot_timeout=240, skip_srk_prompts=False):
    subprocess.run(
        ["/srv/e2e/u64/aem_vm.sh", "start", rom, log_path, disk_path, tpmdir, extra_nic, "0"],
        check=True
    )
    t0 = time.time()
    sent_pass_1 = False
    sent_pass_2 = False
    while time.time() - t0 < boot_timeout:
        txt = open(log_path, errors="replace").read() if os.path.exists(log_path) else ""
        if not sent_pass_1:
            if "Linux version" in txt and ("bochs-drmdrmfb" in txt or "cryptsetup" in txt or "Cryptography Setup" in txt):
                time.sleep(16)
                if skip_srk_prompts:
                    for _ in range(3):
                        qmp_send_text("x\n")
                        time.sleep(3.5)
                    time.sleep(5)
                    qmp_send_text("<LAB_LUKS_PASS>\n")
                else:
                    qmp_send_text("\n")
                    time.sleep(6)
                    qmp_send_text("<LAB_LUKS_PASS>\n")
                sent_pass_1 = True
                print(f"[{os.path.basename(log_path)}] Sent unlock sequence (skip_srk={skip_srk_prompts}) at +{int(time.time()-t0)}s", flush=True)
        if sent_pass_1 and os.path.exists(f"{VMD}/hvc1.sock"):
            try:
                rc, out, _ = hvc_exec("echo DOM0_UP", timeout=8)
                if rc == 0 and "DOM0_UP" in out:
                    print(f"[{os.path.basename(log_path)}] dom0 hvc1 READY at +{int(time.time()-t0)}s", flush=True)
                    return open(log_path, errors="replace").read()
            except Exception:
                pass
        if sent_pass_1 and not sent_pass_2 and (time.time() - t0 > 90):
            qmp_send_text("<LAB_LUKS_PASS>\n")
            sent_pass_2 = True
            print(f"[{os.path.basename(log_path)}] Sent retry LUKS unlock at +{int(time.time()-t0)}s", flush=True)
        time.sleep(3)
    raise RuntimeError(f"Boot timeout for {log_path}")

def run_probe_boot(tag, rom, snap_disk, snap_tpm, extra_nic=""):
    tmp_disk = f"{VMD}/tmp-probe.qcow2"
    tmp_tpm = "/tmp/u64-aem-tpm-probe"
    if os.path.exists(tmp_disk):
        os.remove(tmp_disk)
    shutil.rmtree(tmp_tpm, ignore_errors=True)
    shutil.copy2(snap_disk, tmp_disk)
    shutil.copytree(snap_tpm, tmp_tpm)
    log_path = f"{LOGS}/{tag}.log"
    serial_txt = boot_and_unlock(rom, log_path, tmp_disk, tmp_tpm, extra_nic=extra_nic, boot_timeout=240)
    check_cmd = (
        "echo '=== PCRS ==='; "
        "tpm2_pcrread sha256:0,1,2,3,4,5,6,7,13; "
        "echo '=== AEM_UNSEAL_JOURNAL ==='; "
        "journalctl -b --no-pager | grep -iE 'anti-evil-maid|Freshness token|Unsealing text secret|Never type in|Extending PCR|unseal' | head -n 60 || true; "
        "echo '=== DIRECT_UNSEAL_CHECK ==='; "
        "set +e; "
        "TDIR=/var/lib/anti-evil-maid/aem/tpms; "
        "BOOT_TDIR=$(find /boot/aem /var/lib/anti-evil-maid -name 'secret.txt.sealed2' 2>/dev/null | head -n 1); "
        "echo SEALED_TXT=$BOOT_TDIR; "
        "if [ -n \"$BOOT_TDIR\" ]; then "
        "  SDIR=$(dirname \"$BOOT_TDIR\"); "
        "  /bin/bash -c 'source /usr/sbin/anti-evil-maid-lib && Z=$(tpmzsrk) && tpmunsealdata \"$Z\" \"'\"$BOOT_TDIR\"'\" /tmp/u64-check-unseal \"'\"$SDIR\"'\" && echo DIRECT_UNSEAL_OK=$(cat /tmp/u64-check-unseal) || echo DIRECT_UNSEAL_FAILED'; "
        "  rm -f /tmp/u64-check-unseal; "
        "fi"
    )
    rc, jout, _ = hvc_exec(check_cmd, timeout=90)
    open(f"{LOGS}/{tag}-dom0.txt", "w").write(jout)
    hvc_exec("poweroff", timeout=15)
    time.sleep(8)
    vm_stop()
    os.remove(tmp_disk)
    shutil.rmtree(tmp_tpm, ignore_errors=True)

    freshness_ok = "Freshness token unsealed." in jout and "Freshness token valid, continuing." in jout
    freshness_fail = "Freshness token unsealing failed!" in jout
    direct_ok = "DIRECT_UNSEAL_OK=U64_AEM_SECRET_TOKEN_VERIFIED" in jout
    direct_fail = "DIRECT_UNSEAL_FAILED" in jout
    probe_ran = "UNMEASURED_CBFS_PAYLOAD_EXECUTED_BEFORE_OS" in serial_txt
    tampblock = "TAMPBLOCK starting" in serial_txt
    pcrs = {}
    for m in re.finditer(r"^\s*(\d+)\s*:\s*0x([0-9A-Fa-f]{64})", jout, re.M):
        pcrs[int(m.group(1))] = m.group(2).lower()
    res = {
        "tag": tag,
        "initrd_unsealed": freshness_ok,
        "initrd_failed": freshness_fail,
        "direct_unseal_ok": direct_ok,
        "direct_unseal_failed": direct_fail,
        "probe_ran": probe_ran,
        "tampblock_ran": tampblock,
        "pcrs": pcrs,
    }
    print(f"RESULT {tag}: initrd_ok={freshness_ok} initrd_fail={freshness_fail} direct_ok={direct_ok} probe_ran={probe_ran} tampblock={tampblock} pcr1={pcrs.get(1,'-')[:12]} pcr2={pcrs.get(2,'-')[:12]} pcr4={pcrs.get(4,'-')[:12]}", flush=True)
    for ln in jout.splitlines():
        if any(k in ln for k in ["Freshness token", "Unsealing text", "Never type in", "DIRECT_UNSEAL", "SEALED_TXT"]):
            print("  LINE:", ln.strip()[:140], flush=True)
    return res

def reseal_and_snapshot(tag, rom, base_disk, base_tpm, out_disk, out_tpm, skip_srk_prompts=False):
    shutil.rmtree(out_tpm, ignore_errors=True)
    if os.path.exists(out_disk):
        os.remove(out_disk)
    shutil.copy2(base_disk, out_disk)
    shutil.copytree(base_tpm, out_tpm)
    log_path = f"{LOGS}/seal-{tag}.log"
    boot_and_unlock(rom, log_path, out_disk, out_tpm, boot_timeout=240, skip_srk_prompts=skip_srk_prompts)
    cmd = (
        "set -euo pipefail; "
        "echo '=== PCRS BEFORE RESEAL ==='; "
        "tpm2_pcrread sha256:0,1,2,3,4,5,6,7,13; "
        "if ! tpm2_getcap handles-persistent | grep -q 0x81000001; then "
        "  echo '=== RE-INITIALIZING TPM AFTER VBOOT CLEAR ==='; "
        "  anti-evil-maid-tpm-setup -z 2>&1; "
        "fi; "
        "sed -i 's/^SEAL=.*/SEAL=\"--pcr 0 --pcr 1 --pcr 2 --pcr 3 --pcr 4 --pcr 5 --pcr 6 --pcr 7 --pcr 13\"/' /etc/anti-evil-maid.conf; "
        "anti-evil-maid-seal \"\" 2>&1; "
        "echo RESEAL_RC=$?; "
        "find /boot/aem -maxdepth 4 -ls 2>/dev/null || true; "
        "sync"
    )
    rc, out, err = hvc_exec(cmd, timeout=180)
    open(f"{LOGS}/seal-{tag}-dom0.txt", "w").write(out + "\n" + err)
    print(f"SEAL {tag}: rc={rc}", flush=True)
    for ln in out.splitlines():
        if any(k in ln for k in ["Sealed ", "RESEAL_RC", "Bad PCR", "TPM identity", "RE-INITIALIZING"]):
            print("  SEAL:", ln[:130], flush=True)
    assert "RESEAL_RC=0" in out, f"Reseal {tag} failed: {out[-800:]}"
    hvc_exec("poweroff", timeout=15)
    time.sleep(8)
    vm_stop()

def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else "matrix"
    summary = {}
    if mode == "all":
        boot_and_unlock(f"{ROMS}/coreboot-q35-measured-seabios.rom", f"{LOGS}/aem-01-seal-cbA.log", f"{VMD}/r432.qcow2", "/tmp/u64-aem-tpm", boot_timeout=240)
        seal_cmd = (
            "set -euo pipefail; "
            "echo '=== PCRS ON BOOT 1 ==='; "
            "tpm2_pcrread sha256:0,1,2,3,4,5,6,7,13,17,18,19; "
            "echo '=== TEST 1: STOCK DRTM SEAL (PCRs 13,17,18,19) ==='; "
            "\\cp -f /etc/anti-evil-maid.conf.stock /etc/anti-evil-maid.conf; "
            "set +e; anti-evil-maid-seal \"\" 2>&1; echo STOCK_DRTM_SEAL_RC=$?; set -e; "
            "echo '=== TEST 2: SRTM SEAL (PCRs 0-7 + 13) ==='; "
            "sed -i 's/^SEAL=.*/SEAL=\"--pcr 0 --pcr 1 --pcr 2 --pcr 3 --pcr 4 --pcr 5 --pcr 6 --pcr 7 --pcr 13\"/' /etc/anti-evil-maid.conf; "
            "grep '^SEAL=' /etc/anti-evil-maid.conf; "
            "anti-evil-maid-seal \"\" 2>&1; echo SRTM_SEAL_RC=$?; "
            "systemctl disable anti-evil-maid-seal.service 2>/dev/null || true; "
            "find /boot/aem /var/lib/anti-evil-maid -maxdepth 4 -ls 2>/dev/null || true; "
            "sync"
        )
        rc, out, err = hvc_exec(seal_cmd, timeout=180)
        open(f"{LOGS}/aem-01-seal-cbA-dom0.txt", "w").write(out + "\n" + err)
        print(out, flush=True)
        assert "SRTM_SEAL_RC=0" in out, f"SRTM seal failed: {out}"
        hvc_exec("poweroff", timeout=15)
        time.sleep(8)
        vm_stop()
        shutil.copy2(f"{VMD}/r432.qcow2", f"{VMD}/r432-sealed-cbA.qcow2")
        shutil.rmtree("/tmp/u64-aem-tpm-sealed-cbA", ignore_errors=True)
        shutil.copytree("/tmp/u64-aem-tpm", "/tmp/u64-aem-tpm-sealed-cbA")
        print("SNAPSHOT_CBA_SEALED_OK", flush=True)

    series_a = [
        ("AEM-A1-stock", f"{ROMS}/coreboot-q35-measured-seabios.rom", ""),
        ("AEM-A2-no-oprom", f"{ROMS}/coreboot-q35-measured-seabios.rom", ",romfile="),
        ("AEM-A3-romstage-tamper", f"{ROMS}/cb-A3-romstage-tamper.rom", ""),
        ("AEM-A4-unmeasured-cbfs", f"{ROMS}/cb-A4-unmeasured-cbfs.rom", ""),
        ("AEM-A5-img-probe-chain", f"{ROMS}/cb-A5-chain.rom", ""),
    ]
    if mode != "series_bcd":
        for tag, rom, nic in series_a:
            summary[tag] = run_probe_boot(tag, rom, f"{VMD}/r432-sealed-cbA.qcow2", "/tmp/u64-aem-tpm-sealed-cbA", extra_nic=nic)
    else:
        for tag, _, _ in series_a:
            s_txt = open(f"{LOGS}/{tag}.log", errors="replace").read()
            j_txt = open(f"{LOGS}/{tag}-dom0.txt", errors="replace").read()
            pcrs = {int(m.group(1)): m.group(2).lower() for m in re.finditer(r"^\s*(\d+)\s*:\s*0x([0-9A-Fa-f]{64})", j_txt, re.M)}
            summary[tag] = {
                "tag": tag,
                "initrd_unsealed": ("Freshness token unsealed." in j_txt and "Freshness token valid, continuing." in j_txt),
                "initrd_failed": "Freshness token unsealing failed!" in j_txt,
                "direct_unseal_ok": False,
                "direct_unseal_failed": False,
                "probe_ran": "UNMEASURED_CBFS_PAYLOAD_EXECUTED_BEFORE_OS" in s_txt,
                "tampblock_ran": "TAMPBLOCK starting" in s_txt,
                "pcrs": pcrs,
            }
            print(f"LOADED_CACHED {tag}: initrd_ok={summary[tag]['initrd_unsealed']} fail={summary[tag]['initrd_failed']} probe={summary[tag]['probe_ran']}", flush=True)

    reseal_and_snapshot("cbB", f"{ROMS}/coreboot-q35-vboot-rwab-seabios.rom", f"{VMD}/r432-sealed-cbA.qcow2", "/tmp/u64-aem-tpm-sealed-cbA", f"{VMD}/r432-sealed-cbB.qcow2", "/tmp/u64-aem-tpm-sealed-cbB", skip_srk_prompts=True)
    series_b = [
        ("AEM-B1-vboot-stock", f"{ROMS}/coreboot-q35-vboot-rwab-seabios.rom", ""),
        ("AEM-B2-vboot-ro-bootblock", f"{ROMS}/cb-B2-vboot-ro-bootblock.rom", ""),
        ("AEM-B3-vboot-rwa-tamper", f"{ROMS}/cb-B3-vboot-rwa-tamper.rom", ""),
        ("AEM-B4-vboot-rwab-tamper", f"{ROMS}/cb-B4-vboot-rwab-tamper.rom", ""),
        ("AEM-B5-vboot-img-probe", f"{ROMS}/cb-B5-chain.rom", ""),
    ]
    for tag, rom, nic in series_b:
        summary[tag] = run_probe_boot(tag, rom, f"{VMD}/r432-sealed-cbB.qcow2", "/tmp/u64-aem-tpm-sealed-cbB", extra_nic=nic)

    reseal_and_snapshot("cbFix", f"{ROMS}/cb-vboot-proto-fixed.rom", f"{VMD}/r432-sealed-cbA.qcow2", "/tmp/u64-aem-tpm-sealed-cbA", f"{VMD}/r432-sealed-cbFix.qcow2", "/tmp/u64-aem-tpm-sealed-cbFix", skip_srk_prompts=True)
    series_c = [
        ("AEM-C1-fixed-stock", f"{ROMS}/cb-vboot-proto-fixed.rom", ""),
        ("AEM-C2-fixed-ro-bootblock-tamper", f"{ROMS}/cb-vboot-proto-fixed-tampered.rom", ""),
    ]
    for tag, rom, nic in series_c:
        summary[tag] = run_probe_boot(tag, rom, f"{VMD}/r432-sealed-cbFix.qcow2", "/tmp/u64-aem-tpm-sealed-cbFix", extra_nic=nic)

    reseal_and_snapshot("sbFix", f"{ROMS}/cb-sb-arm2-fixed-stock.rom", f"{VMD}/r432-sealed-cbA.qcow2", "/tmp/u64-aem-tpm-sealed-cbA", f"{VMD}/r432-sealed-sbFix.qcow2", "/tmp/u64-aem-tpm-sealed-sbFix", skip_srk_prompts=False)
    series_d = [
        ("AEM-D1-sbfix-stock", f"{ROMS}/cb-sb-arm2-fixed-stock.rom", ""),
        ("AEM-D2-sbfix-imgprobe", f"{ROMS}/cb-sb-arm2-fixed-imgprobe.rom", ""),
    ]
    for tag, rom, nic in series_d:
        summary[tag] = run_probe_boot(tag, rom, f"{VMD}/r432-sealed-sbFix.qcow2", "/tmp/u64-aem-tpm-sealed-sbFix", extra_nic=nic)

    open(f"{LOGS}/aem-matrix-summary.json", "w").write(json.dumps(summary, indent=2))
    print("\n=== AEM_MATRIX_ALL_DONE ===", flush=True)
    for k, v in summary.items():
        print(f"  {k}: initrd_ok={v['initrd_unsealed']} initrd_fail={v['initrd_failed']} direct_ok={v['direct_unseal_ok']} probe_ran={v['probe_ran']} tampblock={v['tampblock_ran']}", flush=True)

if __name__ == "__main__":
    main()
