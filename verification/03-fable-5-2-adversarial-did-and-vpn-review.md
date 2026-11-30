# Adversarial verification: folder 02 (outside threat model) and folder 03 (VPN guides)

Stance: skeptical maintainer. Another agent amended six fix commits while this review ran; everything below was re-checked at remote time 2026-11-30 00:10 against the current exports: gui-agent `2b814c9`, core-agent `d1ddb7b`, core-admin `92dbd71`, core-admin-linux `723e642`, stubdom `800343e`, usb-proxy `0f20afc` (other repos unchanged). Method: read-only `git show`/`git diff` of each repo's `origin/main` against `fix/security-hardening`, release-tag greps, the guide texts captured in `reports/vpn-forum-guides/`, one lxml one-liner, and an nft replay in a throwaway `unshare -n` namespace (nothing persisted). Not read (out of scope): `WORKAROUNDS.md`, `audit/`, upstream libvirt and kernel trees, live dom0. Every proof found for these folders is harness or source level (stubbed Xlib, vchan, kernel, Salt); none is a live Qubes 4.3.2 reproduction, and the guide directory holds no leak captures.

Totals over 41 rows: CONFIRMED 12, CONFIRMED_WITH_CAVEAT 15, DOWNGRADED 11, REFUTED 3.

## 1. Folder 02 verdicts

| ID | Claim (filed severity) | Verdict | Basis |
|---|---|---|---|
| D1.1 | gui-agent `handle_window_flags` stack overflow (HIGH) | CONFIRMED_WITH_CAVEAT | `vmside.c:2684-2711`: ATOM/format 8 gives `nitems` up to 40 into `Atom[12]`. Overflowing values are adjacent heap, not chosen; a stack canary (Debian `hardening=+all`) aborts; LPE never shown; no boundary where root is passwordless. Rate MEDIUM. |
| D1.2 | Unchecked property format, 4 sites (MEDIUM) | CONFIRMED | Real OOB reads; only the TARGETS path can crash. Self-DoS. LOW. |
| D1.3 | Clipboard wipe bypass via `CurrentTime` (MEDIUM) | CONFIRMED_WITH_CAVEAT | `vmside.c:1500-1503,1579`. The wipe is opt-in (`gui-agent-clipboard-wipe`, line 3013); the advisory reads as default. |
| D1.4 | NULL deref before first paste (MEDIUM) | CONFIRMED | Self-DoS only. LOW. |
| D1.5 | `MSG_CLIPBOARD_DATA` length wrap (MEDIUM) | DOWNGRADED | Sender is the trusted gui-daemon. Hardening, not a vulnerability. |
| D1.6 | PipeWire UAF, AudioVM XID dropped (MEDIUM) | CONFIRMED_WITH_CAVEAT | UAF real on unload, no attacker trigger. "Audio misrouting" is wrong: unset domid is 0 = dom0, fail-safe; stock `30_qubes.conf` never sets the property. LOW. |
| D2.1 | libvirt `tmp` double free, fail-open stubdom (MEDIUM) | CONFIRMED_WITH_CAVEAT | `0003:76-84`: unsigned enum makes `< 0` dead, no `return NULL`. Double free only on an error return before `tmp` is reassigned, and assumes `g_autofree char *tmp` in libvirt 12.8.0, which the test stubs instead of quoting. Fail-open needs a dom0 template typo: `xen.xml:195-200` emits literals only. |
| D2.2 | xen-pciback suspend NULL deref (MEDIUM) | CONFIRMED_WITH_CAVEAT | Missing check real; harness passes NULL directly. Qubes binds through `modprobe` then sysfs `new_slot`/`bind` (`qubes-pciback.sh:65,92-93`), where failed init fails the probe. Needs `xen-pciback.hide=` deferred init failing. "Any host" overstated. |
| D2.3 | `vchan-socket-proxy` `insiz += -1` (LOW) | CONFIRMED_WITH_CAVEAT | Needs EAGAIN after `select()` on a UNIX socket; shown only with `--wrap=read`. Peer is dom0. |
| D2.4 | Additional defects | CONFIRMED | Low. `xen_pt` `1 << 32` (`qemu/patches/0005:51`) and the empty-argument half of the `dm-argv` defect are listed but not fixed by the exported patch. |
| D3.1 | U2F proxy heap OOB read (MEDIUM) | CONFIRMED_WITH_CAVEAT | `hidemu.py:178-180`. Attacker is a same-qube `qubes`-group user. PING echo overstated: once OOB bytes reach the data area the command byte is OOB too; the dependable leak is the 4-byte channel id. LOW. |
| D3.2 | `ctap2-disable` ignored (MEDIUM) | CONFIRMED | `protocol.py:157-163`. Undocumented both-files setup; dom0 qrexec policy is the real control. LOW. |
| D3.3-5 | Channel wedge, malformed frames, name=serial (LOW) | CONFIRMED | As filed. |
| D4.1 | Paranoid-restore cleanup abort (MEDIUM) | CONFIRMED_WITH_CAVEAT | Easier trigger than filed: a vanished DispVM makes `kill()` raise `QubesVMNotFoundError`, uncaught (`dispvm.py:367-380`), and the untrusted DispVM can cause it. No VM then lingers; pipe and lock end with the CLI process. |
| D4.2 | `qvm-template` key path prefix (LOW) | DOWNGRADED | Path comes from dom0-root-owned repo files. No boundary. |
| D4.3 | `tar2qfile` exits 0 on bad header (MEDIUM) | CONFIRMED_WITH_CAVEAT | Real (`tar2qfile.c:881-899`). It runs in the untrusted backup qube; `restore.py:1595-1616` has no completeness check, which is where the fix belongs. End-to-end truncation not shown. LOW. |
| D4.4 | gptfixer exit 0, NDEBUG, unpack (MEDIUM) | CONFIRMED | Exit 0 and reversed extents real. NDEBUG part hypothetical: no Makefile sets it. LOW. |
| D4.5 | Salt cache-clean status swallowed (MEDIUM) | CONFIRMED_WITH_CAVEAT | Script exit 0 real. `refresh_db` copies upstream Salt `yumpkg`, which ignores the clean code by design. LOW. |
| D4.6 | Misc hardening | CONFIRMED | No boundary crossed. |
| D5.1 | Dotted guivm/audiovm blocks qubesd (MEDIUM) | CONFIRMED | Names allow `.` (`vm/__init__.py:79`), tags do not (`:211`). |
| D5.2 | VT/FF poison `app.save()` (MEDIUM) | CONFIRMED | Re-checked: lxml rejects `\x0b`, `\x0c`; accepts tab, LF, CR. |
| D5.3 | `qubes-dom0-update` progress exit code (MEDIUM) | DOWNGRADED | Not in Qubes 4.3.2: added by `2954f3e`, only in tags `v4.4.0`+; `v4.3.21` has no `PROGRESS_REPORTING`. Real on main. |
| D5.4-5 | API parsing, PTY passphrase (LOW) | CONFIRMED | As filed. |

## 2. Folder 03 verdicts

| ID | Claim (filed severity) | Verdict | Basis |
|---|---|---|---|
| V1.1 | 19141 GUI firewall passes DNS/ICMP (HIGH) | CONFIRMED_WITH_CAVEAT | True, but the guide says so itself and gives the CLI method. MEDIUM. |
| V1.2, R14 | 35168 netns killswitch lost on re-attach (HIGH) | CONFIRMED_WITH_CAVEAT | Source level: udev restarts `qubes-network-uplink@eth0`; `setup-ip:13` replaces the default route. No live capture. |
| V1.3 | IPv6 bypass in 19141 and 38632 (HIGH) | REFUTED | 38632 drops `oifgroup 1` in an `inet` table and adds dom0 rules; 19141's dom0 firewall step drops IPv6. IPv6 is off by default. |
| V1.4, R12 | 38632 lowercase `type=oneshot` (MEDIUM) | CONFIRMED | Real; needs a running downstream qube during early boot and no dom0 rules. LOW. Missed: `Type=simple` also makes script failure fail-open. R12's IPv6 part is refuted. |
| V1.5 | Flowtable bypasses late rules (MEDIUM) | CONFIRMED_WITH_CAVEAT | `vif-route-qubes:133-140`, also `v4.3.40`. Only flows already leaving by the uplink are offloaded. LOW. |
| V1.6, R3 | 19061 `PR-QBS` (LOW / HIGH) | DOWNGRADED | Guide's first line: 4.1 only, use 38632. R3's HIGH contradicts V1.6's LOW. |
| R1 | 19141 overall (HIGH) | DOWNGRADED | See V1.1, V1.3. `rc.local` is in an optional section only. MEDIUM. |
| R2 | 20438 VLESS (HIGH) | REFUTED | The `After=network.target` unit (line 32) is the remote server's. The guide does lock dom0: limit to TCP `1.2.3.4:443`, then `qvm-firewall vless del --rule-no 1` twice (lines 343-353). |
| R4 | 25107 Mullvad app (HIGH) | DOWNGRADED | Guide has ip and ip6 `oifname eth0` drops (lines 135-136); "no IPv6 forward killswitch" is false. inotify break not shown for Mullvad's writer. |
| R5 | 23694 ProtonVPN (HIGH) | DOWNGRADED | The 9.9.9.9 rule is labelled "when no killswitch" (lines 55-57). LOW. |
| R6 | 13749 sys-dns (HIGH) | CONFIRMED_WITH_CAVEAT | Plausible silent dnscrypt bypass on nftables; source only, fedora-36-era guide. |
| R7 | 21172 Mullvad WG (HIGH) | DOWNGRADED | No `set -e`; FORWARD drops precede the `PR-QBS` lines, and iptables-nft rules are live, not "unused". DNS fails closed. Full leak needs `iptables` absent, unverified. |
| R8 | 39005 Amnezia (HIGH) | DOWNGRADED | One in-VM layer is true, but its ip+ip6 forward drop also stops forwarded DNS. MEDIUM. |
| R9 | 19004 Tailscale (HIGH) | REFUTED | Mesh client; no exit node, no anonymity claim. Direct traffic is by design. |
| R10 | 19902 proxy (HIGH) | DOWNGRADED | dom0 rules drop DNS/ICMP and allow only the proxy; breakage is functional. LOW. |
| R11 | 23804 IVPN (MEDIUM) | CONFIRMED_WITH_CAVEAT | As filed; has ip+ip6 killswitch. |
| R13 | 19072 MAC (MEDIUM) | DOWNGRADED | Restates the guide; its `${CONNECTION}/${BOOT}` config rotates per boot. Informational. |
| R15 | 20933 nft guide (LOW) | CONFIRMED | Informational. |

Header: ">250,000 views" holds only for the 27-entry catalog (302,598), which includes printer, Kickstart and MFA guides; the 14 ranked rows with counts total 206,679. The file says "top-20" and lists 15. Views are not deployments.

## 3. Threat-model placement

- All five folder-02 items sit outside the cross-qube boundary. Only D4.1 is borderline, because the untrusted restore DispVM can trigger it; consider folder 01 at LOW.
- Four of five are still titled `QSB-DRAFT-0x` and lack a classification line; only 05 is `DID-05`. Rename them.
- `01-HIGH-IN-VM-...` should be MEDIUM. Its "patch in progress" line is stale: `2b814c9` exists.
- "Affects R4.2" is unverified: the lab clones carry no `v4.2` tags except stubdom (`v4.2.13`, affected).
- Folder 03 severities mix guide defects with dependence on upstream folder-01 bugs; rate the guide as written.

## 4. Patch regression review

1. **Blocker, `qubes-core-agent-linux-firewall-leaks.patch` (`d1ddb7b`), reproduced with nft 1.0.9.** The `qubes-iptables` fix (`ip6tables` to `ipv6`) makes every IPv6-disabled qube, the default, load `qubes-ipv6-disabled.nft`: table `ip6 qbs-filter`, no `ip6 qubes`. The end-user chain `ip6 qubes custom-forward` disappears, so `nft add rule ip6 qubes custom-forward oifname eth0 counter drop` (killswitch in guides 19141, 25107, 23694, 39005, 23804) returns 1. A user script ending with that line exits 1, and the new `fail_closed_forwarding()` then installs `table inet qubes-firewall-script-failed` with `iifgroup 2 drop`: the VPN qube forwards nothing. No leak, but a working documented setup loses all networking. With the base ruleset the line succeeds. Fix: keep an `ip6 qubes` table with empty custom chains in the disabled ruleset. The earlier revision `1853629` also crashed here; the amend fixed that part.
2. Same patch: any non-zero user script now blocks all forwarding. Existing scripts ending in a harmless non-zero command lose networking with no dom0-visible notice. Needs an opt-out.
3. Same patch: `qubes-nmhook` now handles `down` and `dns-change`. When an NM WireGuard tunnel drops, `dnat-dns` is pointed back at upstream resolvers. With 19141's GUI firewall this creates the ISP-DNS leak that the top-20 file calls "Bug A" in 25107. Base left the DNAT on the VPN resolver. Source-level reasoning, not replayed.
4. Stubdom `rootfs/init` (`800343e`): the amend drops empty arguments again, so QEMU no longer receives them, but the advisory still lists that dropping as a defect and the patch no longer fixes it (`-append ""` still shifts the next argument). The rewrite sits on every HVM boot path and has had no live HVM boot. Hold.
5. gui-agent: two unrelated behaviour changes ride along (`SUPPORTED_ATOMS` 6 to 7 now advertises `_NET_WM_STATE_HIDDEN`; the dead `_XEMBED_INFO` branch is switched on). `errx(1)` for `len > 256000` kills the GUI agent, yet the daemon has no sender cap (`xside.c:1047`); drain and ignore instead. The TARGETS check needs only format 32, not type `XA_ATOM`. One 71 KB commit with 15+ fixes is not minimal.
6. core-admin: `sanitize` now also rejects tab, LF and CR, though only VT/FF were needed, so `echo value |` clients break. `default_guivm`/`default_audiovm` get no pre-set check. `core-admin-evidence.md` is 544 bytes with no test names or logs.
7. admin-client: the realpath check silently skips a key symlinked outside the keys directory; confirm in dom0 with `ls -l /etc/qubes/repo-templates/keys/`.
8. u2f: FIFO eviction at 128 channels lets a local writer invalidate an active channel; use LRU. Salt: the new `return False` in `refresh_db` skips check-update, and all three internal callers discard it (lines 1501, 2082, 3611). `qvm-template-repo-query`: `read -r -a` reads the first line only.
9. No regression found: libvirt (applies with `patch --fuzz=0` on 12.8.0), kernel (+3 lines), usb-proxy, linux-utils, `${PIPESTATUS[0]}`.

## 5. Workaround check

- Folder-02 advisories carry no "Am I affected?", workaround or verify section. Safe read-only checks:
  - D5.3, dom0: `grep -c PROGRESS_REPORTING /usr/bin/qubes-dom0-update` (0 = not affected).
  - D1.3, qube: `test -e /run/qubes-service/gui-agent-clipboard-wipe && echo enabled`.
  - D3.2, sys-usb: `ls /etc/qubes/ctap[12]-disable /usr/local/etc/qubes/ctap[12]-disable` (both protocols = affected). Workaround: deny `u2f.*` and `ctap.*` in dom0 policy.
  - D2.2, dom0: `grep -o 'xen-pciback.hide=[^ ]*' /proc/cmdline` (empty = default sysfs bind path).
- V1.1 fix: valid syntax. The final `drop` is redundant and `reset` briefly allows everything, so run it with sys-vpn halted. Verify: `qvm-firewall sys-vpn list` shows no `dns` or `icmp` row.
- V1.2 fix: `disable-default-route` is real (`setup-ip:49,123`). `nft add rule inet user-vpn forward-filter ...` fails as written: that table exists only in guide 38632. Create table and chain first.
- V1.3 fix (`qvm-features sys-vpn ipv6 ''`): valid and harmless.
- V1.4 fix: `DefaultDependencies=no` with a script under `/rw/config` needs `RequiresMountsFor=/rw`, or the unit can run before `/rw` is mounted.
- V1.5 fix: `conntrack -F` needs `conntrack-tools`, absent from minimal templates.
- Top-20 fixes that write to `ip6 qubes custom-forward` fail on a patched IPv6-disabled qube (section 4, item 1).
