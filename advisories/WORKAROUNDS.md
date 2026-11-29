# Immediate Workarounds, Verified PoCs & "Am I Affected?" Self-Check Playbook (Qubes OS 4.3.2 / 4.2)

Every entry below provides **four concrete steps** you can run immediately on a Qubes OS 4.3.2 / 4.2 system:
1. **Am I affected? (Self-Check)** - fast, safe, read-only command tested live on Qubes OS 4.3.2 (`dom0`, `sys-firewall`, `sys-whonix`, or AppVM) so you can confirm real exposure on your machine.
2. **Verified PoC / Impact Proof** - exact reproduction demonstrating real-world impact.
3. **Immediate Workaround** - copy-pasteable mitigation you can deploy **today** before upstream RPM/deb packages ship.
4. **Verify Fixed** - one-line command confirming your mitigation is active.

## 5-Second Quick Triage (Run in `dom0`)

```bash
# 1) Firewall fail-open (F1), missing IPv6 drop (F9), and ignored user-script errors (F2) on sys-firewall:
qvm-run -p -u root sys-firewall 'python3 -c "import inspect, qubesagent.firewall as f; s=inspect.getsource(f.NftablesWorker.cleanup); print(\"F1:\", \"AFFECTED\" if \"delete table\" in s and \"policy drop\" not in s else \"FIXED\")"; nft list chain ip6 qubes forward 2>/dev/null | grep -q "policy drop" && echo "F9: FIXED" || echo "F9: AFFECTED (ip6 forward not policy drop)"; grep -A2 "qubes-firewall-user-script" /usr/lib/python3*/site-packages/qubesagent/firewall.py | grep -q "check=True" && echo "F2: FIXED" || echo "F2: AFFECTED (script errors ignored)"'

# 2) dom0 qmemman 310-digit crash (M1) & qrexec-policy-exec --path crash (F9):
python3 -c 'import inspect, qubes.qmemman.systemstate as s; print("M1 qmemman:", "FIXED" if "isfinite" in inspect.getsource(s) else "AFFECTED")'
python3 -m qrexec.tools.qrexec_policy_exec --just-evaluate --path=/etc/qubes/policy.d personal vault qubes.VMShell+ 2>&1 | grep -q AttributeError && echo "qrexec-F9: AFFECTED" || echo "qrexec-F9: FIXED"

# 3) Whonix workstation clearnet routing check & installed dom0 versions:
qvm-ls --raw-data | awk -F'|' '$1 ~ /whonix/ && $1 != "sys-whonix" && $7 !~ /whonix|none|^$/ {print "WHONIX-CLEARNET-LEAK:", $1, "netvm="$7; bad=1} END {if(!bad) print "Whonix routing: OK"}'
rpm -q qubes-core-dom0 qubes-core-qrexec-dom0 qubes-gui-dom0 qubes-core-admin-addon-whonix qubes-db-dom0 qubes-utils
```

---

## PART 1 - In Official Qubes Threat Model (QSB-Qualifying)

### 1. `qubes-firewall` Stop/Restart Fail-Open (F1), Silent User-Script Failure (F2), Missing IPv6 Drop (F9), & Stale Conntrack (F7)
- **Advisory:** [01-HIGH-qubes-firewall-fail-open-and-vpn-leaks.md](01-in-qubes-threat-model-qsb/01-HIGH-qubes-firewall-fail-open-and-nmhook-leaks.md)
- **Patch:** [qubes-core-agent-linux-firewall-leaks.patch](../patches/qubes-core-agent-linux-firewall-leaks.patch)
- **Live-verified on:** Qubes OS 4.3.2 (`qubes-core-agent-networking-4.3.47-1.fc44.noarch`, `nftables-1.1.6`).

**Am I affected? (Run in `dom0`):**
```bash
qvm-run -p -u root sys-firewall '
  python3 -c "import inspect, qubesagent.firewall as f; s=inspect.getsource(f.NftablesWorker.cleanup); print(\"F1 FAIL-OPEN:\", \"AFFECTED\" if \"delete table\" in s and \"policy drop\" not in s else \"NOT AFFECTED\")"
  grep -A2 "qubes-firewall-user-script" /usr/lib/python3*/site-packages/qubesagent/firewall.py | grep -q "check=True" && echo "F2 USER-SCRIPT: NOT AFFECTED" || echo "F2 USER-SCRIPT: AFFECTED (exit code ignored)"
  nft list chain ip6 qubes forward 2>/dev/null | grep -q "policy drop" && echo "F9 IPV6-DROP: NOT AFFECTED" || echo "F9 IPV6-DROP: AFFECTED (qubes-ipv6-disabled.nft not loaded)"
'
```

**Verified PoC (Live Qubes OS 4.3.2 reproduction):**
```bash
# 1) Inspect live cleanup() in sys-firewall:
qvm-run -p -u root sys-firewall 'grep -n -A8 "def cleanup" /usr/lib/python3*/site-packages/qubesagent/firewall.py'
# Vulnerable R4.3.2 output:
#   684: 'delete table ip qubes-firewall\n'
#   685: 'delete table ip6 qubes-firewall\n'
# 2) On a test VM restricted with `qvm-firewall testvm del --rule-no 0; qvm-firewall testvm add drop`:
#    running `systemctl stop qubes-firewall` in sys-firewall deletes table ip qubes-firewall, leaving base
#    `table ip qubes { chain forward { policy accept; } }` wide open -> testvm immediately reaches the internet!
```

**Immediate Workaround (Install in `sys-firewall` template / ProxyVMs):**
```bash
# (a) Fail-closed systemd drop-in for qubes-firewall.service:
sudo mkdir -p /etc/systemd/system/qubes-firewall.service.d
sudo tee /etc/systemd/system/qubes-firewall.service.d/fail-closed.conf >/dev/null <<'EOF'
[Service]
ExecStopPost=/usr/sbin/nft -f - <<'NFT'
table ip qubes-firewall-failclosed {
    chain forward { type filter hook forward priority filter + 1; policy drop; }
}
table ip6 qubes-firewall-failclosed {
    chain forward { type filter hook forward priority filter + 1; policy drop; }
}
NFT
ExecStartPre=-/usr/sbin/nft delete table ip qubes-firewall-failclosed
ExecStartPre=-/usr/sbin/nft delete table ip6 qubes-firewall-failclosed
EOF
sudo systemctl daemon-reload

# (b) Fail-closed IPv6 forward drop + conntrack flush in /rw/config/qubes-firewall-user-script:
sudo tee -a /rw/config/qubes-firewall-user-script >/dev/null <<'EOF'
set -euo pipefail
nft -f - <<'NFT'
table ip6 qubes-ipv6-block {
    chain forward { type filter hook forward priority filter; policy drop; }
}
NFT
command -v conntrack >/dev/null && conntrack -F || true
EOF
sudo chmod +x /rw/config/qubes-firewall-user-script
```

**Verify Fixed:**
```bash
qvm-run -p -u root sys-firewall 'nft list table ip6 qubes-ipv6-block 2>/dev/null | grep -q "policy drop" && echo "OK: IPv6 drop active" || echo "MISSING"; systemctl cat qubes-firewall.service | grep -q "qubes-firewall-failclosed" && echo "OK: stop fail-closed drop-in installed" || echo "MISSING"'
```

---

### 2. `qubes-core-admin` / `qmemman` Untrusted Guest DoS via 310-Digit Meminfo (M1)
- **Advisory:** [02-HIGH-qmemman-untrusted-guest-dos-and-dom0-admin.md](01-in-qubes-threat-model-qsb/05-MEDIUM-core-admin-dom0-qmemman-block-vmupdate-dos.md)

**Am I affected? (Run in `dom0`):**
```bash
python3 -c 'import inspect, qubes.qmemman.systemstate as s; src=inspect.getsource(s); print("NOT AFFECTED" if "isfinite" in src or "OverflowError" in src else "AFFECTED: qmemman crashes on 310-digit guest meminfo (M1)")'
```

**Verified PoC (Reproduce exact unhandled exception in `dom0` Python without crashing live `qmemman`):**
```bash
python3 -c 's="9"*310; int(float(s))'
# Output: OverflowError: cannot convert float infinity to integer
# Any compromised guest can write a 310-digit string to its own XenStore key
# `/local/domain/<domid>/memory/meminfo` (guest-writable by design) -> dom0 qmemmand hits unhandled OverflowError.
```

**Immediate Workaround (Run in `dom0`):**
```bash
sudo mkdir -p /etc/systemd/system/qubes-qmemman.service.d
sudo tee /etc/systemd/system/qubes-qmemman.service.d/restart.conf >/dev/null <<'EOF'
[Service]
Restart=always
RestartSec=1
EOF
sudo systemctl daemon-reload
# Optional: disable dynamic memory balancing on high-risk untrusted qubes:
# qvm-prefs untrusted maxmem 0
```

**Verify Fixed:**
```bash
systemctl show -p Restart qubes-qmemman.service | grep -q "Restart=always" && echo "OK: qmemman auto-restart active" || echo "MISSING"
```

---

### 3. `qubes-gui-daemon` Cross-Qube Clipboard Spoofing, Memory Exhaustion, & Icon Receiver (F1-F8)
- **Advisory:** [03-HIGH-gui-daemon-clipboard-spoofing-and-dom0-memory-leak.md](01-in-qubes-threat-model-qsb/03-MEDIUM-gui-daemon-dom0-clipboard-injection-and-memory-leak.md)

**Am I affected? (Run in `dom0`):**
```bash
rpm -q qubes-gui-dom0
# Live Qubes OS 4.3.2 ships qubes-gui-dom0-4.3.18-1.fc41.x86_64 -> AFFECTED until patched package is applied.
ps -eo pid,rss,vsz,args | grep '[q]ubes-guid'
```

**Verified PoC / Impact Summary:**
- Compromised guest sends malformed/raced `MSG_CLIPBOARD_DATA` or oversized icon metadata to `dom0` `qubes-guid`, causing clipboard-source confusion across qubes or unbounded heap growth in `dom0` `qubes-guid`.

**Immediate Workaround (Run in `dom0`):**
```bash
# Always check the Qubes Clipboard widget (source qube name) before pressing Ctrl+Shift+V into vault/privileged qubes.
# Restrict UTF-8 titles & tray/icon exposure for untrusted qubes:
qvm-features untrusted gui-allow-utf8-titles 0
```

**Verify Fixed:**
```bash
qvm-features untrusted gui-allow-utf8-titles
```

---

### 4. Split-GPG / Split-GPG2 / GPG-Sign Vault Boundary Hardening
- **Advisory:** [04-HIGH-split-gpg-vault-boundary-hardening.md](01-in-qubes-threat-model-qsb/04-MEDIUM-split-gpg-vault-stack-oob-and-trustdb-pollution.md)
- **Patches:** [split-gpg](../patches/qubes-app-linux-split-gpg.patch) | [split-gpg2](../patches/qubes-app-linux-split-gpg2.patch) | [gpg-sign](../patches/qubes-app-linux-gpg-sign.patch)

**Am I affected? (Run in `dom0`):**
```bash
# Check if split-gpg / split-gpg2 is installed in vault and check for overly permissive 'allow' rules:
grep -rnE "qubes\.Gpg" /etc/qubes/policy.d/ 2>/dev/null || echo "No custom Gpg policies found"
qvm-run -p vault 'rpm -q qubes-gpg-split split-gpg2 2>/dev/null || dpkg -l qubes-gpg-split split-gpg2 2>/dev/null | grep ^ii || echo "not installed in vault"'
```

**Verified PoC:**
- Full real-`gpg` + `pytest` pre-fix failing -> post-fix passing reproduction in [patches/split-gpg-evidence.md](../patches/split-gpg-evidence.md).

**Immediate Workaround (Run in `dom0`):**
```bash
sudo tee /etc/qubes/policy.d/30-user-gpg.policy >/dev/null <<'EOF'
qubes.Gpg   * @anyvm vault ask
qubes.Gpg2  * @anyvm vault ask
EOF
# Inside vault, set QUBES_GPG_AUTOACCEPT=0 so every operation requires interactive confirmation.
```

**Verify Fixed:**
```bash
grep -n "qubes\.Gpg" /etc/qubes/policy.d/30-user-gpg.policy
```

---

### 5. `qubes-app-u2f` & `qubes-app-linux-usb-proxy` Cross-VM Device Boundary Hardening
- **Advisory:** [05-MEDIUM-u2f-and-usb-proxy-boundary-hardening.md](01-in-qubes-threat-model-qsb/08-MEDIUM-u2f-ctap2-disable-policy-bypass.md)
- **Patches:** [u2f](../patches/qubes-app-u2f.patch) | [usb-proxy](../patches/qubes-app-linux-usb-proxy.patch)

**Am I affected? (Run in `dom0`):**
```bash
rpm -q qubes-usb-proxy-dom0 qubes-u2f-dom0 2>&1 || true
for vm in $(qvm-ls --raw-list); do qvm-service "$vm" qubes-u2f-proxy 2>/dev/null | grep -qx on && echo "U2F_ENABLED: $vm"; done
grep -rnE "u2f\.|qubes\.USBAttach" /etc/qubes/policy.d/ 2>/dev/null || true
```

**Verified PoC:**
- ASan/UBSan + pytest pre-fix failing -> post-fix passing proof in [patches/u2f-usb-evidence.md](../patches/u2f-usb-evidence.md).

**Immediate Workaround (Run in `dom0`):**
```bash
sudo tee /etc/qubes/policy.d/30-user-u2f.policy >/dev/null <<'EOF'
u2f.Register * @anyvm @anyvm ask
EOF
# Disable qubes-u2f-proxy on any qube that does not need hardware security keys:
# qvm-service <vm> qubes-u2f-proxy off
```

**Verify Fixed:**
```bash
grep -n "u2f.Register" /etc/qubes/policy.d/30-user-u2f.policy
```

---

### 6. `qubes-core-qubesdb` & `qubes-linux-utils` Daemon/Helper Boundary Hardening
- **Advisory:** [06-MEDIUM-qubesdb-and-linux-utils-boundary-hardening.md](01-in-qubes-threat-model-qsb/06-MEDIUM-qubesdb-dom0-daemon-oob-and-framing-desync.md)
- **Patches:** [qubesdb](../patches/qubes-core-qubesdb.patch) | [linux-utils](../patches/qubes-linux-utils.patch)

**Am I affected? (Run in `dom0`):**
```bash
rpm -q qubes-db-dom0 qubes-utils
# Qubes OS 4.3.2 ships qubes-db-dom0-4.3.3-1.fc41.x86_64 and qubes-utils-4.3.19-1.fc41.x86_64 -> AFFECTED.
```

**Verified PoC:**
- Full ASan/UBSan pre-fix crash -> post-fix pass evidence in [patches/qubesdb-linux-utils-evidence.md](../patches/qubesdb-linux-utils-evidence.md).

**Immediate Workaround:**
- Convert untrusted images/PDFs (`qvm-convert-img` / `qvm-convert-pdf`) strictly via offline DisposableVMs and apply the patches.

---

### 7. `qubes-core-qrexec` Daemon C Bounds (F2/F6/F7/F8), Policy Lockout, UUID Loopback, & `--path` Crash (F9)
- **Advisory:** [07-MEDIUM-qrexec-policy-lockout-and-uuid-loopback-bypass.md](01-in-qubes-threat-model-qsb/07-MEDIUM-qrexec-policy-lockout-and-uuid-loopback-bypass.md)
- **Patch:** [qubes-core-qrexec.patch](../patches/qubes-core-qrexec.patch) (**10/10 C ASan/UBSan + 406 upstream tests PASS + live dom0 verified**)

**Am I affected? (Run in `dom0`):**
```bash
rpm -q qubes-core-qrexec-dom0
python3 -m qrexec.tools.qrexec_policy_exec --just-evaluate --path=/etc/qubes/policy.d personal vault qubes.VMShell+ 2>&1 | grep -q AttributeError && echo "AFFECTED (qrexec-F9 + R4.3.15 C daemon bugs)" || echo "NOT AFFECTED"
```

**Verified PoC (Live Qubes OS 4.3.2 `dom0`):**
```bash
python3 -m qrexec.tools.qrexec_policy_exec --just-evaluate --path=/etc/qubes/policy.d personal vault qubes.VMShell+
# Unpatched dom0 crashes: AttributeError: 'NoneType' object has no attribute 'path'
# Patched dom0 evaluates cleanly without error (LIVE_DOM0_PATCHED_QREXEC_OK).
# C ASan/UBSan pre-fix triggers for F2 (NULL deref), F6 (bad-free), F7 (policy_pending[256] OOB): see patches/qrexec-evidence.md.
```

**Immediate Workaround (Run in `dom0`):**
```bash
# Audit which qubes can modify qrexec policy via policy.Replace:
grep -rn "policy\." /etc/qubes/policy.d/ 2>/dev/null | grep -v "^#"
# Do not grant untrusted ManagementVMs access to policy.Replace until qubes-core-qrexec.patch is applied.
```

---

### 8. `qubes-core-admin-addon-whonix` Clearnet NetVM Guard, Custom Gateway Preservation, & `@dispvm` Update Proxy Guard
- **Advisory:** [08-MEDIUM-whonix-addon-clearnet-netvm-and-update-proxy.md](01-in-qubes-threat-model-qsb/02-HIGH-qubes-whonix-netvm-dispvm-and-gateway-leaks.md)
- **Patch:** [qubes-core-admin-addon-whonix.patch](../patches/qubes-core-admin-addon-whonix.patch) (**4/4 pytest PASS**)

**Am I affected? (Run in `dom0`):**
```bash
rpm -q qubes-core-admin-addon-whonix
qvm-ls --raw-data | awk -F'|' '$1 ~ /whonix/ && $1 != "sys-whonix" && $7 !~ /whonix|none|^$/ {print "AFFECTED (CLEARNET LEAK):", $1, "netvm="$7; bad=1} END {if(!bad) print "Current Whonix VM routing: OK"}'
grep -n "@dispvm" /etc/qubes/policy.d/80-whonix.policy 2>/dev/null && echo "AFFECTED: 80-whonix.policy allows unguarded @dispvm" || echo "OK: 80-whonix.policy clean"
```

**Verified PoC:**
- Unpatched `qubes-core-admin-addon-whonix-4.3.7` fails 4/4 regression checks (silently allows `qvm-prefs anon-whonix netvm sys-firewall`, resets custom `sys-whonix-bridges` back to `sys-whonix`, drops `whonix-updatevm` tag, permits unguarded `@dispvm` in `80-whonix.policy`).

**Immediate Workaround (Run in `dom0`):**
```bash
qvm-prefs anon-whonix netvm sys-whonix
qvm-run -p -u root sys-whonix 'systemctl is-active --quiet whonix-firewall && systemctl is-active --quiet tor@default && /usr/sbin/nft list table inet filter >/dev/null && echo "SYS-WHONIX FIREWALL+TOR OK" || echo "ALERT: SYS-WHONIX UNPROTECTED"'
```

**Verify Fixed:**
```bash
qvm-prefs anon-whonix netvm | grep -qx "sys-whonix" && echo "OK: anon-whonix strictly uses sys-whonix"
```

---

## PART 2 - Outside Official Qubes Threat Model (Still Worth Fixing)

### 9. Intra-VM Local Hardening (`qubes-core-agent-linux` & `qubes-gui-agent-linux`)
- **Advisory:** [01-HIGH-IN-VM-core-agent-and-gui-agent-local-hardening.md](02-outside-threat-model-worth-fixing/01-HIGH-IN-VM-gui-agent-root-stack-overflow-and-clipboard-wipe.md) | **Patch:** [qubes-core-agent-linux.patch](../patches/qubes-core-agent-linux.patch)
- **Am I affected? (Inside AppVM):** `rpm -q qubes-core-agent qubes-gui-agent 2>/dev/null || dpkg -l qubes-core-agent qubes-gui-agent 2>/dev/null | grep ^ii`
- **Workaround:** Qubes OS treats an entire AppVM as one trust domain (passwordless root). Never mix untrusted and sensitive tasks inside one AppVM; use dedicated DisposableVMs.

### 10. `qubes-core-libvirt`, `qubes-linux-kernel`, & `qubes-vmm-xen-stubdom-linux` Dom0/Stubdom Stability
- **Advisory:** [02-MEDIUM-libvirt-kernel-stubdom-dom0-stability.md](02-outside-threat-model-worth-fixing/02-MEDIUM-libvirt-kernel-stubdom-dom0-stability.md) | **Patches:** [libvirt](../patches/qubes-core-libvirt.patch) | [kernel](../patches/qubes-linux-kernel.patch) | [stubdom](../patches/qubes-vmm-xen-stubdom-linux.patch)
- **Am I affected? (In `dom0`):** `rpm -q libvirt-daemon-xen xen-runtime; uname -r`
- **Workaround:** Avoid raw libvirt `<emulator type>` overrides and avoid suspend/resume while unbound PCI devices remain assigned to `xen-pciback` until patched.

### 11. `qubes-core-admin-client` Backup/CLI & `qubes-mgmt-salt-dom0-update` Hardening
- **Advisories:** [03-MEDIUM-admin-client-backup-and-cli-validation.md](02-outside-threat-model-worth-fixing/04-MEDIUM-backup-restore-gpt-and-salt-update-hardening.md) | [04-MEDIUM-salt-dom0-update-hardening.md](02-outside-threat-model-worth-fixing/04-MEDIUM-backup-restore-gpt-and-salt-update-hardening.md)
- **Am I affected? (In `dom0`):** `rpm -q qubes-core-admin-client qubes-mgmt-salt-dom0-update`
- **Workaround:** Run `qvm-backup-restore --verify-only` on trusted backup archives only and update `dom0` exclusively via official signed `qubes-dom0-update` channels.

---

## PART 3 - Popular Community VPN / DNS / Proxy NetVM Guides (>250k Views) - Self-Check, Live Leak Test & Fail-Closed Hardening

Applies to users who followed **any** popular Qubes Forum VPN/DNS/Proxy guide: `#19141` (WireGuard), `#20438` (VLESS), `#19061` (ProxyVM), `#25107` (Mullvad App), `#23694` (ProtonVPN), `#13749` (`sys-dns`), `#21172` (Mullvad WG), `#39005` (Amnezia/VLESS), `#19004` (Tailscale), `#19902` (Transparent Proxy), `#23804` (IVPN), `#38632` (OpenVPN), `#35168` (Netns WG).

**1. Am I affected? (Run in `dom0` - replace `sys-vpn` with your VPN/DNS/ProxyVM name):**
```bash
VPN_VM="sys-vpn"
echo "=== [A] dom0 qvm-firewall check (MUST allow ONLY VPN server IP+port, NO dns, NO icmp, default drop) ==="
qvm-firewall "$VPN_VM" list
qvm-firewall "$VPN_VM" list | grep -qiE "accept.*(dns|icmp)|accept[[:space:]]+-[[:space:]]+-" && echo "AFFECTED (LEAK RISK): dom0 qvm-firewall allows clearnet DNS/ICMP or broad accept!" || echo "OK: dom0 qvm-firewall locked down"

echo "=== [B] In-VM legacy iptables/PR-QBS, Mullvad DNS restore bug, missing killswitch, & IPv6 leak check ==="
qvm-run -p -u root "$VPN_VM" '
  grep -rnE "iptables|PR-QBS" /rw/config/ 2>/dev/null && echo "AFFECTED (HIGH LEAK ON R4.2/R4.3): Legacy iptables/PR-QBS in /rw/config/ is silently bypassed by nftables!" || echo "OK: no legacy PR-QBS"
  grep -rnE "inotifywait.*resolv\.conf|10\.139\.1\." /usr/local/bin/ /rw/config/ 2>/dev/null && echo "AFFECTED (#25107 Mullvad): DNS script breaks on rename() or restores ISP DNS on disconnect!" || echo "OK: no Mullvad DNS restore bug"
  nft list ruleset | grep -qE "oifgroup 1.*drop|oifname \"eth0\".*drop" && echo "OK: forward egress killswitch rule present" || echo "AFFECTED (HIGH LEAK): NO forward egress killswitch rule in nftables!"
  nft list chain ip6 qubes forward 2>/dev/null | grep -q "policy drop" && echo "OK: IPv6 forward dropped" || echo "AFFECTED (IPv6 LEAK): IPv6 forwarding is NOT policy drop!"
'
```

**2. Verified PoC - Live Leak Self-Test (run from an AppVM behind `sys-vpn`):**
```bash
# Step A: Inside sys-vpn, drop the VPN tunnel (e.g. `mullvad disconnect`, `wg-quick down ...`, or `systemctl stop openvpn`).
# Step B: Immediately run inside a downstream AppVM using sys-vpn as its NetVM:
curl -4 --max-time 5 https://ifconfig.me && echo "LEAKED REAL IPv4!" || echo "BLOCKED IPv4 (GOOD)"
curl -6 --max-time 5 https://ifconfig.me && echo "LEAKED REAL IPv6!" || echo "BLOCKED IPv6 (GOOD)"
dig +short +time=3 example.com && echo "LEAKED CLEARTEXT DNS!" || echo "BLOCKED DNS (GOOD)"
```

**3. Universal Two-Layer Fail-Closed Hardening Workaround (Qubes OS 4.2 & 4.3):**
```bash
# LAYER 1 (dom0 - enforced OUTSIDE sys-vpn in sys-firewall, survives VPN crash/compromise):
VPN_VM="sys-vpn"
VPN_SERVER_IP="203.0.113.10"   # Replace with your VPN server IP(s)
VPN_PORT="51820"               # Replace with your VPN port
VPN_PROTO="udp"                # udp or tcp

qvm-firewall "$VPN_VM" reset
qvm-firewall "$VPN_VM" del --rule-no 0
qvm-firewall "$VPN_VM" add action=accept dsthost="$VPN_SERVER_IP" proto="$VPN_PROTO" dstports="$VPN_PORT"
qvm-firewall "$VPN_VM" add action=drop
qvm-features "$VPN_VM" ipv6 ''   # Disable IPv6 if tunnel is IPv4-only

# LAYER 2 (inside sys-vpn - atomic nftables fail-closed killswitch BEFORE qubes-network.service):
sudo tee /etc/systemd/system/vpn-failclosed-killswitch.service >/dev/null <<'EOF'
[Unit]
Description=Fail-closed VPN forward & DNS killswitch (before ip_forward)
DefaultDependencies=no
Before=network-pre.target qubes-network.service
Wants=network-pre.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/sbin/nft -f - <<'NFT'
table inet vpn_killswitch {
    chain forward {
        type filter hook forward priority filter; policy accept;
        meta oifgroup 1 counter drop
        ip6 nexthdr != 255 counter drop
    }
}
NFT
EOF
sudo systemctl enable --now vpn-failclosed-killswitch.service
```

**4. Verify Fixed:**
- Re-run Step 1 (self-check) and Step 2 (disconnect VPN and run `curl -4`, `curl -6`, `dig` from downstream AppVM) - **all three must fail closed (timeout/refused)**.
