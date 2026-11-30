# How to Test Your Own Qubes OS 4.3 System & Protect Yourself Today

Every issue below gives you **plain-English instructions** to:
1. **Reproduce the actual leak or bug safely** (using real multi-terminal commands like `tcpdump` in `sys-net` + a test sender loop in `personal` + the trigger in `sys-firewall` — never just a code check).
2. **Apply an immediate workaround** today before upstream updates ship.
3. **Re-run the exact same test** to verify **0 packets leak** (or the bug no longer triggers).

---

## 1. Test & Fix: Stopping or Restarting `qubes-firewall` Leaks Traffic From Blocked Qubes

**What happens:** When `qubes-firewall` stops or restarts inside `sys-firewall` (or a VPN qube), it deletes its nftables enforcement tables. Even though `dom0` still shows `action=drop` for a qube, packets flow straight out through `sys-net` to the internet.

**Verbatim live proof from our upgraded Qubes OS 4.3.2 (`qubes-core-agent-networking-4.3.48`) lab:** [`.txt` trace](../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt) · [`.cast` replay](../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.cast)

### Step 1 — Reproduce the leak live (3 terminals)
1. **In `dom0`**, lock down a test qube (for example `personal` or a disposable test qube) so it should have **zero** internet access:
   ```bash
   qvm-firewall personal reset
   qvm-firewall personal del --rule-no 0
   qvm-firewall personal add action=drop
   qvm-firewall personal list   # Should show only: 0  drop
   ```
2. **Terminal 1 (in `sys-net` — watches what actually leaves your computer toward the ISP):**
   ```bash
   sudo tcpdump -n -l -i eth0 "host 198.51.100.77 and udp port 53532"
   ```
3. **Terminal 2 (in `personal` — sends one tiny test UDP packet every 50 ms to a documentation-only test IP):**
   ```bash
   python3 -c 'import socket,time; s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM);
   while True: s.sendto(b"LEAK",("198.51.100.77",53532)); time.sleep(0.05)'
   ```
   *(Check Terminal 1: while `qubes-firewall` is running normally, you should see **0 packets**.)*
4. **Terminal 3 (in `sys-firewall` — trigger a normal restart or stop):**
   ```bash
   sudo systemctl restart qubes-firewall
   # Or to see sustained leaking (even HTTP 200 OK & DNS): sudo systemctl stop qubes-firewall
   ```
   **What you will see in Terminal 1 (`sys-net`):** Even on a normal `systemctl restart qubes-firewall`, several `UDP` packets from your "blocked" qube immediately appear on `eth0` (in our live AWS Qubes 4.3.2 test, **9 packets leaked across two restarts**, and `systemctl stop` let full `ICMP`, `UDP`, `DNS`, and `HTTP/1.1 200 OK` pass straight through).
5. When done testing, press `Ctrl+C` in Terminals 1 and 2, start `qubes-firewall` if you stopped it, and run `qvm-firewall personal reset` in `dom0`.

### Step 2 — Immediate workaround (install inside the template used by `sys-firewall` and every VPN qube)
```bash
# 1) Create a real nftables rule file that drops all forwarded traffic from downstream qubes:
sudo tee /etc/qubes/qubes-firewall-failclosed.nft >/dev/null <<'EOF'
table inet qubes-firewall-failclosed {}
delete table inet qubes-firewall-failclosed
table inet qubes-firewall-failclosed {
    chain forward {
        type filter hook forward priority filter + 1; policy accept;
        iifgroup 2 drop
    }
}
EOF
sudo nft -c -f /etc/qubes/qubes-firewall-failclosed.nft

# 2) Tell systemd to load that file whenever qubes-firewall stops, and remove it on clean start:
sudo mkdir -p /etc/systemd/system/qubes-firewall.service.d
sudo tee /etc/systemd/system/qubes-firewall.service.d/fail-closed.conf >/dev/null <<'EOF'
[Service]
ExecStopPost=/usr/sbin/nft -f /etc/qubes/qubes-firewall-failclosed.nft
ExecStartPre=-/usr/sbin/nft delete table inet qubes-firewall-failclosed
EOF
sudo systemctl daemon-reload
```

### Step 3 — Verify fixed
Re-run Step 1 with `sudo systemctl stop qubes-firewall` in `sys-firewall`. Terminal 1 (`sys-net` `tcpdump`) must show **`0 packets captured`** and `curl` inside `personal` must time out.

---

## 2. Test & Fix: Popular Community VPN / DNS / Proxy Guides Leaking Real IP & DNS

**What happens:** Many top-viewed Qubes Forum VPN/DNS guides (Mullvad `#25107`/`#21172`, `sys-dns` `#13749`, WireGuard `#19141`, ProtonVPN `#23694`, Amnezia/VLESS `#39005`/`#20438`, Tailscale `#19004`, Transparent Proxy `#19902`, OpenVPN `#38632`) either use old `iptables` / `PR-QBS` commands that fail silently on Qubes 4.2/4.3 (while `qubes-firewall` still reports `active`!), restore ISP DNS when the VPN drops, or have no outer `dom0` killswitch.

### Step 1 — Test if your VPN qube leaks right now (3 terminals)
1. **Terminal 1 (in `sys-net` — watches what leaves toward your ISP):**
   ```bash
   sudo tcpdump -n -l -i eth0 "udp port 53 or host 198.51.100.77 or icmp"
   ```
2. **Terminal 2 (in an AppVM behind your `sys-vpn` qube — continuous probe loop):**
   ```bash
   while true; do
     date +%H:%M:%S
     curl -4s --max-time 3 https://ifconfig.me && echo " <-- LEAKED IPv4!" || echo "IPv4 blocked"
     dig +short +time=2 example.com | head -n1 | grep . && echo " <-- LEAKED DNS!" || echo "DNS blocked"
     sleep 2
   done
   ```
3. **Terminal 3 (in `sys-vpn` — drop the VPN connection):**
   ```bash
   # Use whichever matches your VPN: mullvad disconnect | sudo wg-quick down wg0 | sudo systemctl stop openvpn
   ```
   **What to watch:** If Terminal 2 prints an IP/domain or Terminal 1 (`sys-net` `tcpdump`) shows any `UDP/53` or non-VPN-server packets while the VPN is down, **your VPN setup is leaking**. Also check `qvm-firewall sys-vpn list` in `dom0` — it should allow **only** your VPN server IP and port, with **no** `dns` or `icmp` allow rules.

### Step 2 — Fail-closed two-layer fix (works on Qubes OS 4.2 & 4.3)
```bash
# LAYER 1 (in dom0 — enforced OUTSIDE sys-vpn in sys-firewall so a crashed VPN app cannot bypass it):
VPN_VM="sys-vpn"
VPN_SERVER_IP="203.0.113.10"   # Put your VPN server IP here
VPN_PORT="51820"               # Put your VPN port here
VPN_PROTO="udp"                # udp or tcp
qvm-firewall "$VPN_VM" reset
qvm-firewall "$VPN_VM" del --rule-no 0
qvm-firewall "$VPN_VM" add action=accept dsthost="$VPN_SERVER_IP" proto="$VPN_PROTO" dstports="$VPN_PORT"
qvm-firewall "$VPN_VM" add action=drop
qvm-features "$VPN_VM" ipv6 ""   # Turn off IPv6 if your VPN only tunnels IPv4

# LAYER 2 (inside sys-vpn — blocks forwarding out eth0 BEFORE networking starts):
sudo tee /rw/config/vpn-killswitch.nft >/dev/null <<'EOF'
table inet vpn_killswitch {}
delete table inet vpn_killswitch
table inet vpn_killswitch {
    chain forward {
        type filter hook forward priority filter; policy accept;
        meta oifgroup 1 counter drop
    }
}
EOF
sudo nft -c -f /rw/config/vpn-killswitch.nft
sudo tee /etc/systemd/system/vpn-failclosed-killswitch.service >/dev/null <<'EOF'
[Unit]
Description=Drop forwarded clearnet traffic before networking starts
DefaultDependencies=no
Before=network-pre.target qubes-network.service
Wants=network-pre.target
RequiresMountsFor=/rw

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/sbin/nft -f /rw/config/vpn-killswitch.nft

[Install]
WantedBy=multi-user.target
EOF
sudo systemctl daemon-reload && sudo systemctl enable --now vpn-failclosed-killswitch.service
```

### Step 3 — Verify fixed
Re-run Step 1 (disconnect VPN while Terminal 1 runs `tcpdump` in `sys-net` and Terminal 2 runs the loop). Terminal 2 must show **blocked** on IPv4, IPv6, and DNS, and Terminal 1 must show **0 packets** to any address other than your VPN server IP.

---

## 3. Test & Protect Against: Split-GPG Vault Stack Overflow & Trust Database Poisoning

**What happens:** In legacy Split-GPG v1 (`qubes.Gpg`), a compromised client qube can overflow stack memory in the GPG vault (`multiplex.c:91-92`) or pass `--trusted-key` / `--trust-model classic` to permanently alter trust in your vault's `trustdb.gpg` for every other qube. See [verbatim trace](../traces/02-split-gpg-stack-oob-and-trustdb-poisoning.txt).
- **Check if affected (in `dom0` and your GPG vault):**
  ```bash
  grep -rn "qubes\.Gpg" /etc/qubes/policy.d/ 2>/dev/null || echo "No custom Split-GPG rules"
  qvm-run -p vault 'gpg --export-ownertrust 2>/dev/null | grep ":6:" || true'
  ```
- **Immediate protection:** Switch untrusted client qubes from Split-GPG v1 to **Split-GPG2 (`qubes.Gpg2`)** (which does not use `multiplex.c` or `--trusted-key`), and change any existing `allow` rule for untrusted Split-GPG v1 clients to `ask` (do **not** add new `@anyvm` rules, which would widen default-deny `qubes.Gpg2`). Apply [`patches/qubes-app-linux-split-gpg.patch`](../patches/qubes-app-linux-split-gpg.patch).

---

## 4. Test & Protect Against: Untrusted Qube Silently Replacing Your Global Clipboard (`qubes-gui-daemon`)

**What happens:** If you copy (`Ctrl+Shift+C`) from an untrusted qube once, a malicious process in that qube can delay its reply and overwrite the Qubes global clipboard right after you paste from a trusted qube. See [verbatim trace](../traces/03-gui-daemon-stale-clipboard-and-memory-leak.txt).
- **Check if affected (in `dom0`):** `rpm -q qubes-gui-dom0` (`qubes-gui-dom0-4.3.18` is affected).
- **Immediate protection:** Before pressing `Ctrl+Shift+V` into `vault` or a sensitive qube, glance at the top-right **Qubes Clipboard icon** to confirm the source qube name and byte count, and click **Clear Qubes clipboard** if you copied from an untrusted qube earlier. Apply [`patches/qubes-gui-daemon.patch`](../patches/qubes-gui-daemon.patch).

---

## 5. Test & Protect Against: Any Qube Freezing `dom0`'s Memory Manager (`qmemman`)

**What happens:** Any compromised qube can write a 310-digit number into its own XenStore memory counter, causing `dom0`'s memory balancer (`qmemman`) to hit `OverflowError` on every loop so new qubes cannot start. See [live `dom0` trace](../traces/04-qmemman-310-digit-dom0-freeze.txt).
- **Safe reproduction in `dom0` (runs the real parser in memory without affecting live `qmemmand`):**
  ```bash
  python3 -c 'import qubes.qmemman.algo as a; d=type("D",(),{"domid":"9","mem_used":a.sanitize_and_parse_meminfo("9"*310),"mem_max":2**31})(); a.pref_mem(d)'
  # Unpatched dom0 (including 4.3.53) raises: OverflowError: int too large to convert to float
  ```
- **Immediate protection (in `dom0`):** On high-risk untrusted qubes, set static memory (`qvm-prefs untrusted maxmem 0`) so `qmemman` ignores their XenStore memory counter. If triggered before patching, shutting down the offending qube immediately unfreezes `qmemman`. Apply [`patches/qubes-core-admin.patch`](../patches/qubes-core-admin.patch).
