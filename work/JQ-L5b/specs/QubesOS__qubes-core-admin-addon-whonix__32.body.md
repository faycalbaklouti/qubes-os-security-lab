Whonix qubes still get dom0's timezone in QubesDB, so software running in them can read it with `qubesdb-read /qubes-timezone`. The `anon-timezone` feature (core-admin 4.3.15+) omits `/qubes-timezone`, and nothing enables it for Whonix yet.

This sets `anon-timezone` on local Whonix Gateway and Workstation qubes that have no template (TemplateVMs and StandaloneVMs), skipping Kicksecure qubes. AppVMs and disposables inherit it through `check_with_template()`, which is how `create_qdb_entries()` reads it. Setting it only on template-less qubes lets an AppVM switched from Whonix to Fedora return to local time instead of keeping a stale per-qube feature.

It runs when `whonix-gw` or `whonix-ws` is set (covering newly installed templates and StandaloneVMs right away) and on `domain-add` and `domain-load` (covering existing installations once `qubesd` restarts). Existing `anon-timezone` values are left alone, so `qvm-features whonix-workstation-18 anon-timezone ''` opts out across restarts.

Because the feature lives on the template, `qvm-features anon-whonix anon-timezone` still prints nothing. Check `qvm-features whonix-workstation-18 anon-timezone` (prints `1`), or run `qubesdb-read /qubes-timezone` inside the qube after restarting it (exits non-zero).

### Verification

Key lines from the live run (full traces below):

```text
# dom0 timezone America/New_York; base cc2b3689 RPM; qubesdb-read /qubes-timezone in the Whonix-Workstation AppVM
America/New_York
qdb-rc=0
# head 94a3dc3d RPM, after systemctl restart qubesd
test-gw-template anon-timezone: 1
test-ws-template anon-timezone: 1
# same AppVM, restarted
Failed to read /qubes-timezone
qdb-rc=2
```

Tested on Qubes OS 4.3.2 in a nested KVM lab (KSM on at the outer host; functional checks only; Xen 4.19.6, `qubes-core-dom0-4.3.53-1.fc41`). `qubes-core-admin-addon-whonix-4.3.7-1` RPMs built from base `cc2b3689` and this PR's head `94a3dc3d` were installed in dom0 in turn, with clones of `whonix-workstation-18` and `whonix-gateway-18` and AppVMs based on them. With the head RPM:

- Switching the AppVM's template to `fedora-44-xfce` brought `/qubes-timezone` back (`America/New_York`), and switching back to the Whonix template removed it again.
- An empty `anon-timezone` value (the opt-out) was still empty after restarting `qubesd`, and the template didn't get the feature while it had `kicksecure=1`.
- A Whonix-Gateway AppVM had no `/qubes-timezone` either. Its console logged Tor `Bootstrapped 100% (done)` 15 seconds after qrexec came up; a `systemctl is-active tor@default` taken right after boot still printed `inactive`.
- Going back to the stock RPM left `rpm -V` clean. `PYTHONPATH=test-packages python3 -m pylint qubeswhonix` scores 10.00/10 and `black -l 80 --check` is clean.

Not tested live: a fresh `qvm-template install` (the path where setting `whonix-ws` or `whonix-gw` adds the feature), StandaloneVMs and disposables. The run covered existing templates through `domain-load` after a `qubesd` restart.

Full end-to-end record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/866c754bd8d5493279f533d9abaa2864783118da/proofs/QubesOS__qubes-core-admin-addon-whonix__32/README.md

Fixes QubesOS/qubes-issues#11308

Full traces of the runs above (verbatim; lab host names removed):

<details><summary>Before: base cc2b3689 RPM in dom0</summary>

```text
=== QubesOS/qubes-core-admin-addon-whonix#32 live E2E start 2026-12-13T01:06:40Z ===
dom0 boot_id: 4d6f005e-c18b-4773-b40e-82a531d9513a
PR head SHA: 94a3dc3df92456281ad5876870fd11b782f996b9 (base: cc2b3689c8e0b1f7776dd377043887e4b9302dff)
6.18.64-1.qubes.fc41.x86_64
total_memory           : 14335
free_memory            : 7985
xen_version            : 4.19.6
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-addon-whonix-4.3.7-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
8f3de9cc8800d5eacfa009679503b7d36630af4cfa2a338a9abeffb0b1a75c69  /root/e2e/rpm/qubes-core-admin-addon-whonix-4.3.7-1.fc41.noarch.rpm
4e104f5d9cec923185887ef2fcd379a2a35702c2f064e3c284cebc109d713ae7  /root/e2e/rpm/qubes-core-admin-addon-whonix-4.3.7-1.l5rebuild.fc41.noarch.rpm
6e7e8795ddb29628c83d1e579447c5d333dbd6b65fb06caec1f8d75f0bf73f26  /root/e2e/rpm/qubes-core-admin-addon-whonix-4.3.7-1.pr32.fc41.noarch.rpm
f99d12dab901bbc2c29c294f47313b0708100554ea09510a251e85804ca1bcad  /usr/lib/python3.13/site-packages/qubeswhonix/__init__.py
Backed up dom0 timezone: UTC
$ qvm-create -C AppVM -t fedora-44-xfce -l green --prop netvm= --prop memory=400 --prop maxmem=600 test-fedora
[rc=0]
               Local time: Sat 2026-12-12 20:06:44 EST
           Universal time: Sun 2026-12-13 01:06:44 UTC
                 RTC time: Sun 2026-12-13 01:06:44
                Time zone: America/New_York (EST, -0500)
System clock synchronized: no

=== BEFORE: Stock rebuilt RPM qubes-core-admin-addon-whonix-4.3.7-1.l5rebuild.fc41 ===
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-core-admin-addon-whonix-4.3.7-1.########################################
Cleaning up / removing...
qubes-core-admin-addon-whonix-4.3.7-1.########################################
qubes-core-admin-addon-whonix-4.3.7-1.l5rebuild.fc41.noarch
f99d12dab901bbc2c29c294f47313b0708100554ea09510a251e85804ca1bcad  /usr/lib/python3.13/site-packages/qubeswhonix/__init__.py
Features on Whonix template clones after qubesd restart (stock):
test-gw-template anon-timezone: test-ws-template anon-timezone: $ stop_vm test-ws
$ boot_vm test-ws (2026-12-13T01:06:48Z)
[test-ws Running and qrexec verified at 2026-12-13T01:07:35Z]
Inside Whonix AppVM (test-ws) on stock:
[test-ws:user]$ qubesdb-read /qubes-timezone; echo "qdb-rc=$?"; date; date -u
America/New_York
qdb-rc=0
Sun Dec 13 01:07:36 AM UTC 2026
Sun Dec 13 01:07:36 AM UTC 2026
[rc=0]
$ stop_vm test-ws
[test-ws halted]
$ boot_vm test-fedora (2026-12-13T01:07:42Z)
[test-fedora Running and qrexec verified at 2026-12-13T01:08:19Z]
Inside Fedora AppVM (test-fedora) on stock:
[test-fedora:user]$ qubesdb-read /qubes-timezone; echo "qdb-rc=$?"; date
America/New_York
qdb-rc=0
Sat Dec 12 20:08:20 EST 2026
[rc=0]
$ stop_vm test-fedora
[test-fedora halted]
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/866c754bd8d5493279f533d9abaa2864783118da/proofs/QubesOS__qubes-core-admin-addon-whonix__32/logs/before-stock.log

</details>

<details><summary>After: head 94a3dc3d RPM in dom0</summary>

```text
=== QubesOS/qubes-core-admin-addon-whonix#32 live E2E start 2026-12-13T01:06:40Z ===
dom0 boot_id: 4d6f005e-c18b-4773-b40e-82a531d9513a
PR head SHA: 94a3dc3df92456281ad5876870fd11b782f996b9 (base: cc2b3689c8e0b1f7776dd377043887e4b9302dff)
6.18.64-1.qubes.fc41.x86_64
total_memory           : 14335
free_memory            : 7985
xen_version            : 4.19.6
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-addon-whonix-4.3.7-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
8f3de9cc8800d5eacfa009679503b7d36630af4cfa2a338a9abeffb0b1a75c69  /root/e2e/rpm/qubes-core-admin-addon-whonix-4.3.7-1.fc41.noarch.rpm
4e104f5d9cec923185887ef2fcd379a2a35702c2f064e3c284cebc109d713ae7  /root/e2e/rpm/qubes-core-admin-addon-whonix-4.3.7-1.l5rebuild.fc41.noarch.rpm
6e7e8795ddb29628c83d1e579447c5d333dbd6b65fb06caec1f8d75f0bf73f26  /root/e2e/rpm/qubes-core-admin-addon-whonix-4.3.7-1.pr32.fc41.noarch.rpm
f99d12dab901bbc2c29c294f47313b0708100554ea09510a251e85804ca1bcad  /usr/lib/python3.13/site-packages/qubeswhonix/__init__.py
Backed up dom0 timezone: UTC
$ qvm-create -C AppVM -t fedora-44-xfce -l green --prop netvm= --prop memory=400 --prop maxmem=600 test-fedora
[rc=0]
               Local time: Sat 2026-12-12 20:06:44 EST
           Universal time: Sun 2026-12-13 01:06:44 UTC
                 RTC time: Sun 2026-12-13 01:06:44
                Time zone: America/New_York (EST, -0500)
System clock synchronized: no

=== AFTER: Patched RPM qubes-core-admin-addon-whonix-4.3.7-1.pr32.fc41 (PR #32 head 94a3dc3df924) ===
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-core-admin-addon-whonix-4.3.7-1.########################################
Cleaning up / removing...
qubes-core-admin-addon-whonix-4.3.7-1.########################################
qubes-core-admin-addon-whonix-4.3.7-1.pr32.fc41.noarch
7a233c241eb3f69d70149d75705342c9cef628dd61a223cf23cacde54d1d1352  /usr/lib/python3.13/site-packages/qubeswhonix/__init__.py
Features after qubesd restart (patched):
test-gw-template anon-timezone: 1
test-ws-template anon-timezone: 1
test-ws (AppVM) own anon-timezone: $ boot_vm test-ws (2026-12-13T01:08:29Z)
[test-ws Running and qrexec verified at 2026-12-13T01:09:15Z]
Inside Whonix AppVM (test-ws) on patched:
[test-ws:user]$ qubesdb-read /qubes-timezone; echo "qdb-rc=$?"; date; date -u
Failed to read /qubes-timezone
qdb-rc=2
Sun Dec 13 01:09:16 AM UTC 2026
Sun Dec 13 01:09:16 AM UTC 2026
[rc=0]
$ stop_vm test-ws
[test-ws halted]
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/866c754bd8d5493279f533d9abaa2864783118da/proofs/QubesOS__qubes-core-admin-addon-whonix__32/logs/after-pr32.log

</details>

<details><summary>Regressions on head (template switch, opt-out, Kicksecure, gateway) and restoring the stock RPM</summary>

```text
=== QubesOS/qubes-core-admin-addon-whonix#32 live E2E start 2026-12-13T01:06:40Z ===
dom0 boot_id: 4d6f005e-c18b-4773-b40e-82a531d9513a
PR head SHA: 94a3dc3df92456281ad5876870fd11b782f996b9 (base: cc2b3689c8e0b1f7776dd377043887e4b9302dff)
6.18.64-1.qubes.fc41.x86_64
total_memory           : 14335
free_memory            : 7985
xen_version            : 4.19.6
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-addon-whonix-4.3.7-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
8f3de9cc8800d5eacfa009679503b7d36630af4cfa2a338a9abeffb0b1a75c69  /root/e2e/rpm/qubes-core-admin-addon-whonix-4.3.7-1.fc41.noarch.rpm
4e104f5d9cec923185887ef2fcd379a2a35702c2f064e3c284cebc109d713ae7  /root/e2e/rpm/qubes-core-admin-addon-whonix-4.3.7-1.l5rebuild.fc41.noarch.rpm
6e7e8795ddb29628c83d1e579447c5d333dbd6b65fb06caec1f8d75f0bf73f26  /root/e2e/rpm/qubes-core-admin-addon-whonix-4.3.7-1.pr32.fc41.noarch.rpm
f99d12dab901bbc2c29c294f47313b0708100554ea09510a251e85804ca1bcad  /usr/lib/python3.13/site-packages/qubeswhonix/__init__.py
Backed up dom0 timezone: UTC
$ qvm-create -C AppVM -t fedora-44-xfce -l green --prop netvm= --prop memory=400 --prop maxmem=600 test-fedora
[rc=0]
               Local time: Sat 2026-12-12 20:06:44 EST
           Universal time: Sun 2026-12-13 01:06:44 UTC
                 RTC time: Sun 2026-12-13 01:06:44
                Time zone: America/New_York (EST, -0500)
System clock synchronized: no

=== REGRESSION 1: Switching AppVM template from Whonix (test-ws-template) to Fedora (fedora-44-xfce) and back ===
$ qvm-prefs test-ws template fedora-44-xfce
[rc=0]
$ boot_vm test-ws (2026-12-13T01:09:24Z)
[test-ws Running and qrexec verified at 2026-12-13T01:10:08Z]
[test-ws:user]$ qubesdb-read /qubes-timezone; echo "qdb-rc=$?"; date
America/New_York
qdb-rc=0
Sat Dec 12 20:10:09 EST 2026
[rc=0]
$ stop_vm test-ws
[test-ws halted]
$ qvm-prefs test-ws template test-ws-template
[rc=0]
$ boot_vm test-ws (2026-12-13T01:10:19Z)
[test-ws Running and qrexec verified at 2026-12-13T01:11:11Z]
[test-ws:user]$ qubesdb-read /qubes-timezone; echo "qdb-rc=$?"; date
Failed to read /qubes-timezone
qdb-rc=2
Sun Dec 13 01:11:12 AM UTC 2026
[rc=0]
$ stop_vm test-ws
[test-ws halted]

=== REGRESSION 2: Empty-string opt-out survives qubesd restart ===
Opt-out value after qubesd restart: [] (rc=0)

=== REGRESSION 3: Kicksecure template-less VM skipped (kicksecure=1 does not get anon-timezone) ===
With kicksecure=1, test-ws-template anon-timezone: Without kicksecure, test-ws-template anon-timezone: 1

=== REGRESSION 4: Whonix-Gateway (test-gw) boots with anon-timezone=1 and Tor connects ===
$ stop_vm test-gw
$ boot_vm test-gw (2026-12-13T01:11:26Z)
[test-gw Running and qrexec verified at 2026-12-13T01:12:17Z]
[test-gw:root]$ qubesdb-read /qubes-timezone; echo "gw-qdb-rc=$?"; date; systemctl is-active tor@default onion-grater
Failed to read /qubes-timezone
gw-qdb-rc=2
Sun Dec 13 01:15:16 AM UTC 2026
inactive
active
[rc=0]
2026-12-13T01:12:21Z [test-gw] 
2026-12-13T01:12:32Z [test-gw] Bootstrapped 100% (done): Done
$ stop_vm test-gw
[test-gw halted]
--- Restoring stock dom0 state ---
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-core-admin-addon-whonix-4.3.7-1.########################################
Cleaning up / removing...
qubes-core-admin-addon-whonix-4.3.7-1.########################################
Verified restored dom0 package, rpm -V, & hash:
qubes-core-admin-addon-whonix-4.3.7-1.fc41.noarch
rpm -V qubes-core-admin-addon-whonix: CLEAN
f99d12dab901bbc2c29c294f47313b0708100554ea09510a251e85804ca1bcad  /usr/lib/python3.13/site-packages/qubeswhonix/__init__.py
Timezone=UTC

=== Cleaning up all throwaway test-* qubes ===
$ stop_vm test-ws
$ qvm-remove -f test-ws
[rc=0]
$ stop_vm test-gw
$ qvm-remove -f test-gw
[rc=0]
$ stop_vm test-fedora
$ qvm-remove -f test-fedora
[rc=0]
$ stop_vm test-ws-template
$ qvm-remove -f test-ws-template
[rc=0]
$ stop_vm test-gw-template
$ qvm-remove -f test-gw-template
[rc=0]
All test-* qubes removed cleanly.
=== QubesOS/qubes-core-admin-addon-whonix#32 live E2E end 2026-12-13T01:13:13Z ===
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/866c754bd8d5493279f533d9abaa2864783118da/proofs/QubesOS__qubes-core-admin-addon-whonix__32/logs/regressions-and-restore.log

</details>

Written with AI assistance.
