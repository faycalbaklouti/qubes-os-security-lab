# DOCS-ADV-01: sources for the facts used in the fixes after round 9

This adds to `FACTS-round-8.md` and `FACTS-round-9.md`, whose sources still apply. Collected on 15 December 2026 between 22:50 and 23:00 UTC; each item quotes the source.

## 1. Trace 29 and QSB-128 (02-HIGH)

`traces/29-live-gui-11316-11330ab-pre-and-post-fix.txt`, lines 23 and 53:

```
DOM0_X11_INSPECT win=0x2800188 vm=gui-test override_redirect=1 geom=200x120+200+200 label_color=0xcc0000 pixel(0,0)=0xffffff pixel(center)=0x336699 red_border_pixels=0/1264 (0.0%) blue_interior_pixels=22736/22736
DOM0_X11_INSPECT win=0x2800188 vm=gui-test override_redirect=1 geom=200x120+200+200 label_color=0xcc0000 pixel(0,0)=0xcc0000 pixel(center)=0x336699 red_border_pixels=1264/1264 (100.0%) blue_interior_pixels=22736/22736
```

qubes-secpack `QSBs/qsb-128-2026.txt`, "Impact": "A malicious qube can show a window with no normal decorations and with a white border instead of a frame in its own color." The old 02-HIGH page: "a raised popup window with **no colored Qubes border at all**".

## 2. The #999 pull request and its proof (05-MEDIUM)

`reproducers/H05A-01-to-05-core-admin-firewall-and-devices/test_invariants.py`, `test_2_firewall_expire_timer_dropped_on_load_and_clone` (lines 193 to 236): it creates `work`, saves an expiring rule, reloads `qubes.Qubes(self.xml_path, ...)`, sleeps past the expiry and asserts `events_fired == []` and `api_out == "action=drop\n"`. It never calls `Firewall.clone()`.

GitHub snapshot of 21:43 UTC, `QubesOS__qubes-core-admin__999.json`: `headRefOid` `31f2251218f70cd5e64e65e17a3a05890d726e6f`, state `OPEN`, `updatedAt` `2026-12-15T13:41:01Z`. Its `.diff` and the proof file `proofs/QubesOS__qubes-core-admin__999/0001-firewall-schedule-rule-expiry-on-load-and-clone.patch` have the same 125 added and removed lines in the same four files (`qubes/firewall.py`, `qubes/tests/firewall.py`, `qubes/tests/vm/mix/net.py`, `qubes/vm/mix/net.py`); only the hunk headers differ. `backport-equivalence.txt`: "Commit for main: b9dea620...", "Built and tested live: 434fe072 ...", "identical qubes/firewall.py (21 added, 12 removed)" and so on.

`proofs/QubesOS__qubes-core-admin__999/README.md`, "Result": "In case B, it created the named disposable `test-disp` while `test-dvm` had the same two rules"; table row "B, 8 s after expiry | rule kept, 3 of 3 pings pass | rule gone, 0 of 3 pass"; "Both stock runs gave the same results in the first three rows, in A and B." The runs are dated 14 December 2026 (`[2026-12-14T13:26:36Z]`). Line 192 lists finding, verification, patch, code review, logs, text and text review.

## 3. qubes-linux-kernel backports (06-MEDIUM, README of folder 01)

```
ecc055857f 2026-12-10 13:08:54 +0100 Marek Marczykowski-Górecki  Apply XSA-546 patch   origin/main
57f9b7d155 2026-12-10 13:11:14 +0100 Marek Marczykowski-Górecki  Apply XSA-546 patch   origin/stable-6.18
d5af5f4db6 2026-12-10 13:27:55 +0100 Marek Marczykowski-Górecki  Apply XSA-546 patch   origin/stable-6.12
```

06-MEDIUM's defect table: "The XDP headroom loop | Source and ASan harness only. At most a hang of the net qube." and "The hash cache panic | Source and ASan harness only. At most a crash of the net qube."

## 4. WORKAROUNDS.md (04-HIGH, VPN 02)

Section 4, example A: `qvm-firewall <named-dispvm> reset`, `qvm-firewall <named-dispvm> add drop`, `qvm-firewall <named-dispvm> del --rule-no 0` ("lock down a named disposable to 'drop'"). Example B: "if <named-dispvm> already has your desired rules in RAM ... adding and immediately deleting a dummy rule forces qubesd to write firewall.xml".

Section 21 headings: "### A. User-Created `sys-dns` Qube (`#13749`): Am I Affected, Fail-Closed Fix, and Verification" and "### B. No-Template-Edit VPN Kill-Switch Drop-In (`50-vpn-fail-closed`)". 21A, step 2: "In **`sys-dns`** (or its DVM template if `sys-dns` is a named DisposableVM; if `custom-persist` is enabled, install in `/etc/qubes/qubes-firewall.d/` of the template instead)". 21B: "Layer 2 (inside `<vpn-qube>`, no template edit required unless `custom-persist` is enabled)".

## 5. Folder 03 sources

Trace 13: "# Create a benign dummy tunnel interface wg_test0 (10.200.0.1/24, group 1) on sys-firewall", then "# BEFORE observable: from upstream sys-net (connected to sys-firewall eth0, group 1), route 10.200.0.2/32 via sys-firewall and send 3 packets". 03-MEDIUM line 85 lists "Test it on a throwaway proxy qube with a real VPN interface" as not done.

`docs/community-qubes-core-wg-audit.md`: "A later bare-metal run ([`Trace 63`]...)"; its test table has rows for "Bare-metal Xen 4.19.6 (Trace 60)" and "Bare-metal Xen 4.19.6 (Trace 63)".

The old 03-MEDIUM page: "keeping the same scope bounds (dummy tunnel, group-0/IPv6-only nuances, no real WireGuard/OpenVPN production soak)"; its coverage section: "IPv6-only uplinks skipped by `setup-ip` or an uplink brought up early by NetworkManager can also remain group 0."

`verification/adversarial-review/` holds `07-second-pass-hostile-review.md` and `08-third-pass-deep-hunt-ledger.md`; the first-pass VPN review is `verification/03-fable-5-2-adversarial-did-and-vpn-review.md`. Each of the three VPN reports ends with its own `Models used:` line.

## 6. Old wording kept as the reference

- Old 00a: "A compromised Qubes OS 4.3.2 HVM device-model stubdomain (`sys-net-dm` or `sys-usb-dm`) can force Xen 4.19.6-6 ...".
- Old 08-MEDIUM: "In `run2-post-v4318-t0-D-fullscreen.png` they lie on top of the fullscreen window: on its client area and on the lower 8 rows of the right part of its title bar (x 942–1263, y 47–276)."
- QSB-073 writes "XFCE" ("affect XFCE and KDE"); the pages quote its words unchanged and write "Xfce" outside the quotation marks.
