# Test your own Qubes 4.3 system, and protect it today

> **Updated 30 November 2026 (second review pass).** Section 2 (VPN fail-closed setup) was tested live: 0 leaked lines in every tunnel-down test. Section 8, step 2, was wrong and is corrected. The U2F part of section 9 was removed, because that claim is retracted, and sections 7 to 9 no longer carry first-pass ratings. Sections 6 and 9 (CPU options) are optional hardening: no security impact was shown for the CPU items behind them.

This page is for Qubes OS users. For each issue it gives you three things:

1. **A test** you can run on your own machine to see whether you are affected.
2. **A workaround** you can apply now, before fixed packages exist.
3. **A check** that the workaround worked.

Nothing here weakens your security policy. No step adds an `allow` rule or opens a service.

| Section | Applies to you if | What the workaround is based on |
|---|---|---|
| [1. Firewall](#1-firewall-test-the-leak-and-close-it) | You rely on `qvm-firewall` rules, for example to block a qube or as a VPN kill switch | Tested live: leaked packets before, 0 packets after |
| [2. VPN qube](#2-vpn-qube-test-for-leaks-and-add-a-fail-closed-kill-switch) | You route qubes through a VPN qube | Tested live with guides #19141 and #35168: leaked lines before, 0 after (traces 05 to 08). Still run the test on your own setup. |
| [3. Split-GPG](#3-split-gpg-check-who-your-vault-trusts) | You keep GnuPG keys in a vault qube with classic Split-GPG | Check and clean-up tested against real GnuPG 2.4.4 |
| [4. Clipboard](#4-clipboard-copy-again-before-every-paste) | You copy text between qubes | Habits that follow from how the bug works. No setting exists. |
| [5. dom0 memory manager](#5-dom0-memory-manager-check-and-recover) | Everyone | Self-check run on the live lab. Recovery only, no prevention. |
| [6. CPU side-channel boot options](#6-optional-cpu-side-channel-hardening-boot-options) | AMD Zen 1-4, or Intel 12th generation and newer | From a source audit of Xen. Option names checked against the Xen 4.19.6 source. Not tested on hardware. |

Where a command must run is always stated: **dom0**, or the name of a qube.

---

## 1. Firewall: test the leak and close it

**What happens.** When the `qubes-firewall` service inside your firewall qube stops or restarts, your `qvm-firewall` rules stop being enforced, while dom0 still shows them. Full explanation: [firewall advisory](02-outside-threat-model-worth-fixing/05-LOW-qubes-firewall-stop-and-restart-ip-leak.md).

**Am I affected?** The tested affected version is `qubes-core-agent-networking-4.3.48`. Check yours inside the firewall qube with `rpm -q qubes-core-agent-networking` (Fedora) or `dpkg -l qubes-core-agent-networking` (Debian). The test below tells you for certain.

### Step 1: see the leak (three terminals)

Use a spare test qube, because the first commands replace its firewall rules. Here it is called `personal` and sits behind `sys-firewall`.

**dom0** - give the test qube a single rule, "drop everything":

```bash
qvm-firewall personal reset
qvm-firewall personal del --rule-no 0
qvm-firewall personal add action=drop
qvm-firewall personal list        # must show exactly one rule: drop
```

**Terminal 1, in `sys-net`** - watch what really leaves your machine:

```bash
sudo tcpdump -n -l -i any 'host 198.51.100.77 and udp port 53532'
```

`198.51.100.77` is an address reserved for documentation, so nothing real is contacted. The lab used `-i eth0`; on a laptop the outgoing interface of `sys-net` has another name, which is why `any` is used here. With `any`, one leaked packet may be printed twice. If `tcpdump` is missing, install it in the template (`sudo dnf install tcpdump` or `sudo apt install tcpdump`).

**Terminal 2, in `personal`** - send a small test packet every 50 ms:

```bash
python3 -c 'import socket,time; s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM)
while True: s.sendto(b"LEAK-TEST",("198.51.100.77",53532)); time.sleep(0.05)'
```

Terminal 1 should stay silent. The rule works.

**Terminal 3, in `sys-firewall`** - stop the service, then start it again:

```bash
sudo systemctl stop qubes-firewall      # watch Terminal 1: packets appear
sudo systemctl start qubes-firewall     # Terminal 1 goes silent again
sudo systemctl restart qubes-firewall   # a few packets can slip out during the restart
```

**What the lab saw:** after `stop`, ping requests, a UDP test packet and a full web request (`HTTP/1.1 200 OK`) left `sys-net`, while `qvm-firewall personal list` still showed only `drop`. During restarts, 9 test packets escaped. Capture: [`traces/01`](../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt).

When you are done: press `Ctrl+C` in Terminals 1 and 2, make sure the service is started, and in dom0 run `qvm-firewall personal reset` to give the test qube its default rule back.

### Step 2: workaround

Run this in the **template** your firewall qube is based on (for example `fedora-44-xfce`), and in the template of every VPN qube. Then shut the template down and restart the firewall qube.

```bash
# 1) A rule file that drops everything forwarded from downstream qubes:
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
sudo nft -c -f /etc/qubes/qubes-firewall-failclosed.nft && echo "rule file is valid"

# 2) Load it whenever qubes-firewall stops; remove it when the service starts:
sudo mkdir -p /etc/systemd/system/qubes-firewall.service.d
sudo tee /etc/systemd/system/qubes-firewall.service.d/fail-closed.conf >/dev/null <<'EOF'
[Service]
ExecStopPost=/usr/sbin/nft -f /etc/qubes/qubes-firewall-failclosed.nft
ExecStartPre=-/usr/sbin/nft delete table inet qubes-firewall-failclosed
EOF
sudo systemctl daemon-reload
```

### Step 3: check that it worked

Repeat Step 1 and run `sudo systemctl stop qubes-firewall` in `sys-firewall`. Terminal 1 must stay silent. In the lab this showed `0 packets captured`.

While the service is stopped you can also see the rule in `sys-firewall`:

```bash
sudo nft list table inet qubes-firewall-failclosed
```

**What this does not cover.** The workaround was tested for the stopped state. It was not tested for the short restart window, and it removes its rule just before the service starts, so a brief gap during a restart may remain. Until fixed packages exist, do not restart `qubes-firewall` while qubes that must stay blocked are running behind it. Shut them down first.

---

## 2. VPN qube: test for leaks and add a fail-closed kill switch

> Tested live on 30 November 2026 with guides #19141 and #35168: with this setup, 0 leaked lines in sys-net in every tunnel-down test (traces [05](../traces/05-live-vpn-guide-35168-namespace-kill-switch-after-netvm-change.txt) to [08](../traces/08-live-vpn-guide-19141-strict-command-line-method.txt)).

**What happens.** Several popular community guides leave gaps: DNS or ping allowed past the tunnel, a kill switch that loads late, or no protection outside the VPN qube. What each guide does and does not do: [guide audit](03-community-vpn-guides-leaks/02-HIGH-popular-forum-netvm-guides-ranked-by-views.md).

### Step 1: test your VPN qube (three terminals)

Names used here: `sys-vpn` is your VPN qube, and `work` is a qube whose network qube is `sys-vpn`.

**Terminal 1, in `sys-net`** - watch for traffic that should be inside the tunnel:

```bash
sudo tcpdump -n -l -i any 'host 198.51.100.77 or udp port 53 or icmp'
```

Other qubes that use the network directly also produce DNS and ping here. Shut them down for the test, or only count packets to `198.51.100.77`.

**Terminal 2, in `work`** - keep probing:

```bash
python3 -c 'import socket,time; s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM)
while True: s.sendto(b"VPN-TEST",("198.51.100.77",53533)); time.sleep(0.25)' &
while true; do
  printf '%s  ip=%s  dns=%s\n' "$(date +%T)" \
    "$(curl -4s --max-time 3 https://ifconfig.me || echo blocked)" \
    "$(getent hosts example.com | awk '{print $1; exit}' | grep . || echo blocked)"
  sleep 2
done
```

While the VPN is connected, `ip=` shows the VPN's address and Terminal 1 shows nothing for the test address.

**Terminal 3, in `sys-vpn`** - disconnect the VPN the way you normally would, for example `mullvad disconnect`, `sudo wg-quick down wg0`, or `sudo systemctl stop openvpn-client@<name>`.

**How to read the result.** After the disconnect, Terminal 2 must print `ip=blocked`. Terminal 1 is the ground truth: if it shows packets to `198.51.100.77`, DNS queries on port 53, or pings, your setup leaks. A `dns=` answer in Terminal 2 right after the disconnect can come from a cache; trust Terminal 1.

Stop the background sender in `work` with `kill %1` when you are done.

Also check the rules in **dom0**:

```bash
qvm-firewall sys-vpn list
```

It should allow only your VPN server. A line with `dns` or `icmp` in the "SPECIAL TARGET" or "PROTOCOL" column means DNS or ping may leave outside the tunnel.

### Step 2: two layers that fail closed

**Layer 1, in dom0.** Allow the VPN qube to reach only the VPN server. Run it with the VPN qube shut down, because `reset` briefly allows everything.

```bash
VPN_VM=sys-vpn
VPN_SERVER_IP=203.0.113.10     # your VPN server's address
VPN_PORT=51820                 # your VPN server's port
VPN_PROTO=udp                  # udp or tcp

qvm-shutdown --wait "$VPN_VM"
qvm-firewall "$VPN_VM" reset
qvm-firewall "$VPN_VM" del --rule-no 0
qvm-firewall "$VPN_VM" add action=accept dsthost="$VPN_SERVER_IP" proto="$VPN_PROTO" dstports="$VPN_PORT"
qvm-firewall "$VPN_VM" list    # one accept line for your server, no dns, no icmp
qvm-features "$VPN_VM" ipv6 '' # switch IPv6 off unless your VPN carries it
```

Anything not listed is dropped. This layer is enforced in `sys-firewall`, outside the VPN qube, so it holds even if the VPN program crashes. It depends on the firewall service described in section 1, so apply that workaround too.

**Layer 2, inside the VPN qube.** A kill switch that is loaded before the qube starts forwarding.

In **`sys-vpn`**, create the rule file. `/rw/config` survives restarts:

```bash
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
sudo nft -c -f /rw/config/vpn-killswitch.nft && echo "rule file is valid"
```

`oifgroup 1` is how Qubes marks the uplink interface, so the rule drops everything forwarded towards the uplink for IPv4 and IPv6. Traffic forwarded into the tunnel is not touched.

In the **template of `sys-vpn`**, create and enable the service that loads the file. A file under `/etc` in an ordinary app qube is lost at shutdown, which is why this goes into the template. If `sys-vpn` is a standalone qube, do this in `sys-vpn` itself.

```bash
sudo tee /etc/systemd/system/vpn-failclosed-killswitch.service >/dev/null <<'EOF'
[Unit]
Description=Drop forwarded clearnet traffic before networking starts
DefaultDependencies=no
ConditionPathExists=/rw/config/vpn-killswitch.nft
RequiresMountsFor=/rw
Before=network-pre.target qubes-network.service
Wants=network-pre.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/sbin/nft -f /rw/config/vpn-killswitch.nft

[Install]
WantedBy=multi-user.target
EOF
sudo systemctl daemon-reload
sudo systemctl enable vpn-failclosed-killswitch.service
```

`ConditionPathExists` means the service does nothing in other qubes based on the same template. `RequiresMountsFor=/rw` makes it wait until `/rw` is mounted. Note the capital `T` in `Type=oneshot`; a lower-case `type=` is silently ignored by systemd.

Shut the template down, then start `sys-vpn`.

### Step 3: check that it worked

In **`sys-vpn`**, after it has started:

```bash
systemctl is-active vpn-failclosed-killswitch.service   # active
sudo nft list table inet vpn_killswitch                 # shows the drop rule and its counter
```

Then repeat Step 1. After the disconnect, Terminal 2 must print `ip=blocked` and Terminal 1 must show nothing for the test address, port 53 or ping.

If you ever load kill-switch rules by hand while traffic is already flowing, also clear existing connections with `sudo conntrack -F` (check that the tool exists with `command -v conntrack`). Connections that were already established can otherwise keep flowing past a rule added later; the lab captured exactly that in [`traces/01`](../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt), lines 110-165.

---

## 3. Split-GPG: check who your vault trusts

> Second review pass: both problems were moved out of the threat-model folder (ledger rows QSB04-TRUST and QSB04-OOB). The trust change needs the attacker's key to be in the vault's keyring already, and it does not happen on plain signing. Upstream fixed the memory bug in version 2.0.88. Neither problem was shown on a live system. An earlier version of this section said the dom0 package gives every qube an `ask` rule; that is true only for old dom0 releases (Fedora 32 and older), not for Qubes 4.3.

**What happens.** With classic Split-GPG (the `qubes.Gpg` service), a client qube can make the vault treat a key as ultimately trusted, if that key is already in the vault's keyring, and in version 2.0.87 it can corrupt memory in the vault process. Full explanation: [Split-GPG advisory](02-outside-threat-model-worth-fixing/07-LOW-split-gpg-vault-crash-and-trust-poisoning.md).

### Am I affected?

**dom0** - which qubes may use classic Split-GPG?

```bash
cat /etc/qubes-rpc/policy/qubes.Gpg 2>/dev/null
grep -rn '^qubes\.Gpg\b' /etc/qubes/policy.d/
```

Qubes 4.3 installs no `qubes.Gpg` rule. The `qubes-gpg-split-dom0` package installs its old rule (`$anyvm $anyvm ask`) only on Fedora 32 and older dom0 releases (`rpm_spec/gpg-split-dom0.spec.in`, lines 51 to 54), and the lab's Qubes 4.3 dom0 has no `qubes.Gpg` rule at all. Classic Split-GPG works only after you, or a guide you followed, added a rule. If such a rule says `ask`, the dom0 prompt cannot show which GnuPG options a request carries, so approving a request from a compromised qube is enough for the attack.

No output from either command means no qube is allowed and you are not exposed. Lines with `allow` or `ask` name the qubes that could attack the vault. Rules for `qubes.Gpg2` are Split-GPG2 and are not affected.

**In the vault qube** - has trust already been planted?

```bash
gpg --with-colons --list-keys | awk -F: '$1=="pub" && $2=="u" && $9!="u" {print "SUSPICIOUS: key " $5 " is treated as ultimately trusted, but was never marked so"}'
```

No output is the good result. Your own keys are not reported, because you marked them as trusted yourself.

Do not use `gpg --export-ownertrust` for this. A planted key does not show up there.

### Clean up, if the check reported a key

In the vault qube:

```bash
gpg --batch --update-trustdb
```

Then run the check again. It must print nothing. This rebuilds the trust database from the trust values you set yourself.

The key can be planted again for as long as a compromised client keeps its access, so also do the next step.

### Workaround

1. Move client qubes to Split-GPG2 (`qubes.Gpg2`) where you can. It is a different program without this code.
2. In dom0, narrow the `qubes.Gpg` rules so that only the client qubes that really need the vault are listed, and prefer `ask` over `allow`. The Qubes Split-GPG documentation describes the rule format. Only tighten rules. Do not add new `allow` rules, and do not add rules for all qubes.

There is no safe way to test the memory bug on your own vault. Use the version check instead: in the vault, `rpm -q qubes-gpg-split` or `dpkg -l qubes-gpg-split`. Version 2.0.87 contains the bug; upstream fixed it in 2.0.88.

---

## 4. Clipboard: copy again before every paste

**What happens.** A qube in which you once pressed `Ctrl+Shift+C` can answer that request much later and put its own text into the Qubes clipboard. Full explanation: [clipboard advisory](02-outside-threat-model-worth-fixing/04-MEDIUM-gui-daemon-stale-clipboard-injection.md).

**Am I affected?** In dom0: `rpm -q qubes-gui-dom0`. Version 4.3.18 is the one installed on the tested system.

**Workaround.** There is no setting for this. Three habits remove what the attack needs:

1. **Copy again right before each paste.** Do not press `Ctrl+Shift+V` twice for one copy. The planted text is only delivered by a paste that has no fresh copy before it.
2. **Avoid `Ctrl+Shift+C` in qubes you do not trust.** The attack needs one earlier copy request in the attacker's qube.
3. **Shut down an untrusted qube after copying from it.** The pending request belongs to that qube's own GUI process in dom0 and ends with it.

This was shown in a test harness, not on a live desktop, so there is no live test to run here.

---

## 5. dom0 memory manager: check and recover

**What happens.** Any qube can report an absurdly long number as its memory use. dom0's memory manager then fails on every balancing round until that qube is shut down. Full explanation: [dom0 denial-of-service advisory](02-outside-threat-model-worth-fixing/06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md).

### Am I affected?

**dom0** - this only calls the parser in a separate process. It does not touch the running memory manager.

```bash
python3 -c 'import qubes.qmemman.algo as a; print(a.sanitize_and_parse_meminfo("9"*310))'
```

- A very long number is printed: affected. The value is accepted.
- `None` is printed: fixed. The value is rejected.

To see the actual error on an affected system (also harmless):

```bash
python3 -c 'import qubes.qmemman.algo as a; d=type("D",(),{"domid":"9","mem_used":a.sanitize_and_parse_meminfo("9"*310),"mem_max":2**31})(); a.pref_mem(d)'
# OverflowError: int too large to convert to float
```

The lab ran this on `qubes-core-dom0-4.3.53`: [`traces/04`](../traces/04-qmemman-310-digit-dom0-freeze.txt).

### Recover

There is no tested way to prevent this before the fix. If new qubes stop starting and memory is no longer shared out, shut down your least trusted running qubes one at a time, in dom0:

```bash
qvm-shutdown --wait untrusted      # replace "untrusted" with the qube's name
```

Balancing resumes once the offending qube is gone.

The related problem in the same advisory, a qube growing its helper process in dom0, has no tested workaround either. Shutting the qube down ends that process.

---

## 6. Optional CPU side-channel hardening (boot options)

> Second review pass: no security impact was shown for the CPU items behind these options (ledger rows MA-02 to MA-08). They remain optional hardening that costs performance.

These come from a source audit of Xen 4.19.6-6, summarised in [`audit/tcb/README.md`](../audit/tcb/README.md). They were **not tested on real hardware**, and each costs some performance. The option names below were checked against the Xen 4.19.6 command-line parser and documentation.

| Your CPU | Check in dom0 (run soon after boot) | If affected, add this Xen option | After reboot you should see |
|---|---|---|---|
| **AMD Zen 1 to Zen 4** | `xl dmesg \| grep 'Xen settings'` does not contain `IBPB-ctxt` | `spec-ctrl=ibpb=1` | `IBPB-ctxt` in that line |
| **Intel 12th generation or newer** | `xl dmesg \| grep 'Xen settings'` shows `BHB-Seq: SHORT` and no `BHI_DIS_S+` | `spec-ctrl=bhb-seq=long` | `BHB-Seq: LONG` in that line |

What they do:

- **AMD Zen 1 to Zen 4:** by default Xen does not flush the branch predictor when a CPU core switches from dom0 to a qube, so a qube may be able to learn something about code that dom0 just ran. `spec-ctrl=ibpb=1` makes Xen flush on every switch between virtual CPUs. Xen's documentation describes leaving dom0 out as a deliberate performance choice.
- **Intel 12th generation or newer without the `BHI_DIS_S` control:** Xen uses the short version of a branch-history clearing sequence. Intel's longer version is available but only on request. If the line shows `BHI_DIS_S+`, the hardware control is active and you do not need this.

How to set a Xen option, in **dom0**:

```bash
sudo nano /etc/default/grub                    # or any editor: append the option inside GRUB_CMDLINE_XEN_DEFAULT="..."
sudo grub2-mkconfig -o /boot/grub2/grub.cfg
sudo reboot
```

On an older UEFI installation where `/boot/efi/EFI/qubes/grub.cfg` is a full configuration instead of a short stub, regenerate that file as well.

After the reboot, confirm that Xen accepted the option:

```bash
xl info | grep xen_commandline
xl dmesg | grep 'has invalid value'            # must print nothing
```

Two notes on spelling:

- There is **no** `spec-ctrl=ibpb-entry=dom0` option in Xen 4.19.6. After `ibpb-entry=` the parser accepts only `pv` or `hvm`. Anything else is rejected and has no effect.
- Xen's documentation also offers plain `spec-ctrl=ibpb-entry`, which adds a flush on every entry from dom0 into Xen. That is a heavier alternative to `ibpb=1`.


---

## 7. Paranoid backup restore: limit what a restore may set, and check `net.fake-ip`

> Second review pass: the CRITICAL rating is withdrawn (ledger rows XSW-01 and XSW-02). A paranoid restore keeps some settings and the `backup-restore-mgmt` tag, but the leftover Admin API rights reach only `admin.vm.List` and `admin.vm.Create.*`; `net.fake-ip` values are not validated but reach only that qube's own network rules. The policy below is hardening, not a fix for a shown attack. The rebuilt `qubes-core-admin.patch` lets only dom0 set or remove `backup-restore-*` tags.

### Am I affected?
Run in `dom0`:
```bash
grep -n 'feature-pre-set:net.fake-ip' /usr/lib/python3.*/site-packages/qubes/vm/mix/net.py
qvm-ls --tags | grep -E 'backup-restore-mgmt|backup-restore-storage'
```
If the first command matches `@qubes.events.handler("feature-pre-set:net.fake-ip")` (missing the `domain-` prefix), `dom0` skips IPv4 validation on `net.fake-ip`.

### Immediate Workaround (No RPM Rebuild Required)
Create `/etc/qubes/policy.d/30-hardened-backup-restore.policy` in `dom0` so that a `--paranoid-mode` restore cannot set these tags, features and properties on the qubes it restores:
```text
admin.vm.tag.Set      +backup-restore-mgmt        @tag:backup-restore-mgmt @tag:backup-restore-in-progress deny
admin.vm.tag.Set      +backup-restore-storage     @tag:backup-restore-mgmt @tag:backup-restore-in-progress deny
admin.vm.tag.Set      +backup-restore-in-progress @tag:backup-restore-mgmt @tag:backup-restore-in-progress deny
admin.vm.tag.Set      +anon-gateway               @tag:backup-restore-mgmt @tag:backup-restore-in-progress deny
admin.vm.tag.Set      +whonix-updatevm            @tag:backup-restore-mgmt @tag:backup-restore-in-progress deny
admin.vm.feature.Set  +internal                   @tag:backup-restore-mgmt @tag:backup-restore-in-progress deny
admin.vm.feature.Set  +whonix-gw                  @tag:backup-restore-mgmt @tag:backup-restore-in-progress deny
admin.vm.feature.Set  +whonix-ws                  @tag:backup-restore-mgmt @tag:backup-restore-in-progress deny
admin.vm.feature.Set  +net.fake-ip                @tag:backup-restore-mgmt @tag:backup-restore-in-progress deny
admin.vm.feature.Set  +net.fake-gateway           @tag:backup-restore-mgmt @tag:backup-restore-in-progress deny
admin.vm.feature.Set  +net.fake-netmask           @tag:backup-restore-mgmt @tag:backup-restore-in-progress deny
admin.vm.property.Set +autostart                  @tag:backup-restore-mgmt @tag:backup-restore-in-progress deny
admin.vm.property.Set +virt_mode                  @tag:backup-restore-mgmt @tag:backup-restore-in-progress deny
admin.vm.property.Set +kernel                     @tag:backup-restore-mgmt @tag:backup-restore-in-progress deny
admin.vm.property.Set +provides_network           @tag:backup-restore-mgmt @tag:backup-restore-in-progress deny
```

### Verify After Mitigation
```bash
qubes-policy-lint /etc/qubes/policy.d/30-hardened-backup-restore.policy
```

---

## 8. `qubes.StartApp` long app IDs, and replacing preloaded disposables after a firewall change

> Second review pass: the preloaded-disposable problem was shown live ([trace 09](../traces/09-live-preloaded-disposables-keep-old-firewall.txt)). Step 2 below is corrected: the earlier command did not remove the old preloads.

### Am I affected?
Run in any TemplateVM:
```bash
grep -n 'hash-app-dispvm' /etc/qubes-rpc/qubes.StartApp
```
If line 24 reads `== arg:` instead of `== arg.encode():`, a `service.app-dispvm.<app>` rule does not take effect for apps whose `.desktop` ID is longer than 37 characters (no default template ships such an ID; no security impact demonstrated).

### Immediate Workaround
1. Inside each TemplateVM (as `root`):
   ```bash
   sed -i 's|qubes_db.read("/hash-app-dispvm/" + arg_hash) == arg:|qubes_db.read("/hash-app-dispvm/" + arg_hash) == arg.encode():|' /etc/qubes-rpc/qubes.StartApp
   ```
2. If disposables are preloaded, replace them whenever you tighten the firewall rules or tags of their disposable template (for example `default-dvm`). **Corrected on 30 November 2026:** the earlier command here (setting `preload-dispvm-max` on `default-dvm`) does not do this. In a live test both old preloads stayed and both still reached the network ([trace 09](../traces/09-live-preloaded-disposables-keep-old-firewall.txt)). The sequence below worked in the same test: 0 of 3 requests got out. In `dom0`:
   ```bash
   qvm-features dom0 preload-dispvm-max          # note this number, for example 2
   qvm-features dom0 preload-dispvm-max 0
   qvm-features default-dvm preload-dispvm       # repeat until this prints nothing
   qvm-features dom0 preload-dispvm-max 2        # put back the number you noted
   ```
   **Check that it worked** (once new preloads exist): each preloaded disposable must list the same rules as its template.
   ```bash
   qvm-firewall default-dvm list
   for vm in $(qvm-features default-dvm preload-dispvm); do echo "== $vm"; qvm-firewall "$vm" list; done
   ```

---

## 9. Firstboot USB keyboard, and optional E-core isolation

> Second review pass: the U2F policy claim (XSW-07) is retracted, so its check and workaround were removed from this section. The E-core item (MA-02) has no demonstrated security impact.

### Am I affected?
Run in `dom0`:
```bash
# 1. Check unintended USB keyboard allow rules left by Firstboot:
grep -rn 'qubes.InputKeyboard' /etc/qubes/policy.d/

# 2. Check if running on an Intel 12th-15th Gen Hybrid CPU with shared-L2 E-core modules:
xl info | grep -E 'nr_cpus|threads_per_core|xen_commandline'
```

### Immediate Workarounds
- **USB keyboard (`DOM0-REM-01`):** If you do **not** use a USB keyboard for `dom0`, change `qubes.InputKeyboard * sys-usb dom0 allow` in `/etc/qubes/policy.d/50-config-input.policy` to `ask` or `deny`.
- **Intel Hybrid E-core L2 isolation (`MICROARCH-02`):** Separate P-cores (`Pool-0` for `dom0`/`vault`/`sys-whonix`) from 4-core shared-L2 E-core clusters (`Pool-Ecore` for `untrusted`/`sys-net`) using `xl cpupool-create` and `xl cpupool-cpu-remove`/`add` as documented in [`audit/tcb/novel-microarchitectural-flaws-qubes-xen.md`](../audit/tcb/novel-microarchitectural-flaws-qubes-xen.md).
