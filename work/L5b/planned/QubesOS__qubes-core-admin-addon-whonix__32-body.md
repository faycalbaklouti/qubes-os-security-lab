Whonix qubes currently receive dom0's timezone in QubesDB, so software inside them can read it with `qubesdb-read /qubes-timezone`. The `anon-timezone` feature (`qubes-core-admin` 4.3.15+) omits `/qubes-timezone`, and nothing enables it for Whonix by default.

This sets `anon-timezone=1` on local Whonix Gateway and Workstation qubes that have no template (TemplateVMs and StandaloneVMs), skipping Kicksecure qubes. AppVMs and disposables inherit it through `check_with_template()`, which is how `create_qdb_entries()` reads it. Setting the feature only on template-less qubes lets an AppVM switched from Whonix to Fedora return to local time instead of keeping a stale per-qube feature.

It runs when `whonix-gw` or `whonix-ws` is set (covering newly installed templates and StandaloneVMs) and on `domain-add` and `domain-load` (covering existing installations once `qubesd` restarts). Existing `anon-timezone` values are preserved, so `qvm-features whonix-workstation-18 anon-timezone ''` opts out across restarts.

Because the feature lives on the template, `qvm-features anon-whonix anon-timezone` still prints nothing. Check `qvm-features whonix-workstation-18 anon-timezone` (prints `1`), or run `qubesdb-read /qubes-timezone` inside the qube after restarting it (exits `2`).

### Verification

Tested end to end on Qubes OS 4.3.2 (`xen-4.19.6`, dom0 kernel `6.18.64-1.qubes.fc41`, `qubes-core-dom0-4.3.53-1.fc41`) with dom0 set to `America/New_York`, installing `qubes-core-admin-addon-whonix-4.3.7-1.fc41` RPMs built from base `cc2b3689` and PR head `94a3dc3d` (nested KVM lab, KSM enabled at L0 for capacity; functional check only):

```text
# Base cc2b3689 RPM (dom0 timezone America/New_York):
[e2e-l5-ws:user]$ qubesdb-read /qubes-timezone; echo "qdb-rc=$?"
America/New_York
qdb-rc=0

# PR #32 head 94a3dc3d RPM after systemctl restart qubesd:
e2e-l5-gwt anon-timezone: 1
e2e-l5-wst anon-timezone: 1
[e2e-l5-ws:user]$ qubesdb-read /qubes-timezone; echo "qdb-rc=$?"
Failed to read /qubes-timezone
qdb-rc=2
```

Switching the AppVM's template to `fedora-44-xfce` restored `America/New_York` (`EST`), switching back to Whonix omitted `/qubes-timezone` again, empty-string opt-out (`''`) and `kicksecure=1` skip both held across `qubesd` restarts, and a Whonix-Gateway AppVM booted with `anon-timezone=1` and bootstrapped Tor to `100% (done)`. Fresh `qvm-template install` during the run was not repeated (`domain-load` and feature-set paths were tested on cloned Whonix 18 templates). Unit tests against real `qubes-core-admin` (`8/8`), `PYTHONPATH=test-packages python3 -m pylint qubeswhonix` (`10.00/10`), and `black -l 80 --check` all pass.

Full end-to-end record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/866c754bd8d5493279f533d9abaa2864783118da/proofs/QubesOS__qubes-core-admin-addon-whonix__32/README.md

Full traces of the runs above (verbatim; lab host names scrubbed):

<details><summary>Before: base cc2b3689 RPM on Qubes OS 4.3.2 dom0</summary>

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
8f3de9cc8800d5eacfa009679503b7d36630af4cfa2a338a9abeffb0b1a75c69  /root/completion-20261212/L5-e2e-whonix/rpm/qubes-core-admin-addon-whonix-4.3.7-1.fc41.noarch.rpm
4e104f5d9cec923185887ef2fcd379a2a35702c2f064e3c284cebc109d713ae7  /root/completion-20261212/L5-e2e-whonix/rpm/qubes-core-admin-addon-whonix-4.3.7-1.l5rebuild.fc41.noarch.rpm
6e7e8795ddb29628c83d1e579447c5d333dbd6b65fb06caec1f8d75f0bf73f26  /root/completion-20261212/L5-e2e-whonix/rpm/qubes-core-admin-addon-whonix-4.3.7-1.pr32.fc41.noarch.rpm
f99d12dab901bbc2c29c294f47313b0708100554ea09510a251e85804ca1bcad  /usr/lib/python3.13/site-packages/qubeswhonix/__init__.py
Backed up dom0 timezone: UTC
$ qvm-create -C AppVM -t fedora-44-xfce -l green --prop netvm= --prop memory=400 --prop maxmem=600 e2e-l5-fed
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
e2e-l5-gwt anon-timezone: e2e-l5-wst anon-timezone: $ stop_vm e2e-l5-ws
$ boot_vm e2e-l5-ws (2026-12-13T01:06:48Z)
[e2e-l5-ws Running and qrexec verified at 2026-12-13T01:07:35Z]
Inside Whonix AppVM (e2e-l5-ws) on stock:
[e2e-l5-ws:user]$ qubesdb-read /qubes-timezone; echo "qdb-rc=$?"; date; date -u
America/New_York
qdb-rc=0
Sun Dec 13 01:07:36 AM UTC 2026
Sun Dec 13 01:07:36 AM UTC 2026
[rc=0]
$ stop_vm e2e-l5-ws
[e2e-l5-ws halted]
$ boot_vm e2e-l5-fed (2026-12-13T01:07:42Z)
[e2e-l5-fed Running and qrexec verified at 2026-12-13T01:08:19Z]
Inside Fedora AppVM (e2e-l5-fed) on stock:
[e2e-l5-fed:user]$ qubesdb-read /qubes-timezone; echo "qdb-rc=$?"; date
America/New_York
qdb-rc=0
Sat Dec 12 20:08:20 EST 2026
[rc=0]
$ stop_vm e2e-l5-fed
[e2e-l5-fed halted]
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/866c754bd8d5493279f533d9abaa2864783118da/proofs/QubesOS__qubes-core-admin-addon-whonix__32/logs/before-stock.log

</details>

<details><summary>After: PR #32 head 94a3dc3d RPM on Qubes OS 4.3.2 dom0</summary>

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
8f3de9cc8800d5eacfa009679503b7d36630af4cfa2a338a9abeffb0b1a75c69  /root/completion-20261212/L5-e2e-whonix/rpm/qubes-core-admin-addon-whonix-4.3.7-1.fc41.noarch.rpm
4e104f5d9cec923185887ef2fcd379a2a35702c2f064e3c284cebc109d713ae7  /root/completion-20261212/L5-e2e-whonix/rpm/qubes-core-admin-addon-whonix-4.3.7-1.l5rebuild.fc41.noarch.rpm
6e7e8795ddb29628c83d1e579447c5d333dbd6b65fb06caec1f8d75f0bf73f26  /root/completion-20261212/L5-e2e-whonix/rpm/qubes-core-admin-addon-whonix-4.3.7-1.pr32.fc41.noarch.rpm
f99d12dab901bbc2c29c294f47313b0708100554ea09510a251e85804ca1bcad  /usr/lib/python3.13/site-packages/qubeswhonix/__init__.py
Backed up dom0 timezone: UTC
$ qvm-create -C AppVM -t fedora-44-xfce -l green --prop netvm= --prop memory=400 --prop maxmem=600 e2e-l5-fed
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
e2e-l5-gwt anon-timezone: 1
e2e-l5-wst anon-timezone: 1
e2e-l5-ws (AppVM) own anon-timezone: $ boot_vm e2e-l5-ws (2026-12-13T01:08:29Z)
[e2e-l5-ws Running and qrexec verified at 2026-12-13T01:09:15Z]
Inside Whonix AppVM (e2e-l5-ws) on patched:
[e2e-l5-ws:user]$ qubesdb-read /qubes-timezone; echo "qdb-rc=$?"; date; date -u
Failed to read /qubes-timezone
qdb-rc=2
Sun Dec 13 01:09:16 AM UTC 2026
Sun Dec 13 01:09:16 AM UTC 2026
[rc=0]
$ stop_vm e2e-l5-ws
[e2e-l5-ws halted]
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/866c754bd8d5493279f533d9abaa2864783118da/proofs/QubesOS__qubes-core-admin-addon-whonix__32/logs/after-pr32.log

</details>

<details><summary>Normal-use regressions (template switch, opt-out, Kicksecure skip, Tor bootstrap) and dom0 restore</summary>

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
8f3de9cc8800d5eacfa009679503b7d36630af4cfa2a338a9abeffb0b1a75c69  /root/completion-20261212/L5-e2e-whonix/rpm/qubes-core-admin-addon-whonix-4.3.7-1.fc41.noarch.rpm
4e104f5d9cec923185887ef2fcd379a2a35702c2f064e3c284cebc109d713ae7  /root/completion-20261212/L5-e2e-whonix/rpm/qubes-core-admin-addon-whonix-4.3.7-1.l5rebuild.fc41.noarch.rpm
6e7e8795ddb29628c83d1e579447c5d333dbd6b65fb06caec1f8d75f0bf73f26  /root/completion-20261212/L5-e2e-whonix/rpm/qubes-core-admin-addon-whonix-4.3.7-1.pr32.fc41.noarch.rpm
f99d12dab901bbc2c29c294f47313b0708100554ea09510a251e85804ca1bcad  /usr/lib/python3.13/site-packages/qubeswhonix/__init__.py
Backed up dom0 timezone: UTC
$ qvm-create -C AppVM -t fedora-44-xfce -l green --prop netvm= --prop memory=400 --prop maxmem=600 e2e-l5-fed
[rc=0]
               Local time: Sat 2026-12-12 20:06:44 EST
           Universal time: Sun 2026-12-13 01:06:44 UTC
                 RTC time: Sun 2026-12-13 01:06:44
                Time zone: America/New_York (EST, -0500)
System clock synchronized: no

=== REGRESSION 1: Switching AppVM template from Whonix (e2e-l5-wst) to Fedora (fedora-44-xfce) and back ===
$ qvm-prefs e2e-l5-ws template fedora-44-xfce
[rc=0]
$ boot_vm e2e-l5-ws (2026-12-13T01:09:24Z)
[e2e-l5-ws Running and qrexec verified at 2026-12-13T01:10:08Z]
[e2e-l5-ws:user]$ qubesdb-read /qubes-timezone; echo "qdb-rc=$?"; date
America/New_York
qdb-rc=0
Sat Dec 12 20:10:09 EST 2026
[rc=0]
$ stop_vm e2e-l5-ws
[e2e-l5-ws halted]
$ qvm-prefs e2e-l5-ws template e2e-l5-wst
[rc=0]
$ boot_vm e2e-l5-ws (2026-12-13T01:10:19Z)
[e2e-l5-ws Running and qrexec verified at 2026-12-13T01:11:11Z]
[e2e-l5-ws:user]$ qubesdb-read /qubes-timezone; echo "qdb-rc=$?"; date
Failed to read /qubes-timezone
qdb-rc=2
Sun Dec 13 01:11:12 AM UTC 2026
[rc=0]
$ stop_vm e2e-l5-ws
[e2e-l5-ws halted]

=== REGRESSION 2: Empty-string opt-out survives qubesd restart ===
Opt-out value after qubesd restart: [] (rc=0)

=== REGRESSION 3: Kicksecure template-less VM skipped (kicksecure=1 does not get anon-timezone) ===
With kicksecure=1, e2e-l5-wst anon-timezone: Without kicksecure, e2e-l5-wst anon-timezone: 1

=== REGRESSION 4: Whonix-Gateway (e2e-l5-gw) boots with anon-timezone=1 and Tor connects ===
$ stop_vm e2e-l5-gw
$ boot_vm e2e-l5-gw (2026-12-13T01:11:26Z)
[e2e-l5-gw Running and qrexec verified at 2026-12-13T01:12:17Z]
[e2e-l5-gw:root]$ qubesdb-read /qubes-timezone; echo "gw-qdb-rc=$?"; date; systemctl is-active tor@default onion-grater
Failed to read /qubes-timezone
gw-qdb-rc=2
Sun Dec 13 01:15:16 AM UTC 2026
inactive
active
[rc=0]
2026-12-13T01:12:21Z [e2e-l5-gw] 
2026-12-13T01:12:32Z [e2e-l5-gw] Bootstrapped 100% (done): Done
$ stop_vm e2e-l5-gw
[e2e-l5-gw halted]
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

=== Cleaning up all throwaway e2e-l5-* qubes ===
$ stop_vm e2e-l5-ws
$ qvm-remove -f e2e-l5-ws
[rc=0]
$ stop_vm e2e-l5-gw
$ qvm-remove -f e2e-l5-gw
[rc=0]
$ stop_vm e2e-l5-fed
$ qvm-remove -f e2e-l5-fed
[rc=0]
$ stop_vm e2e-l5-wst
$ qvm-remove -f e2e-l5-wst
[rc=0]
$ stop_vm e2e-l5-gwt
$ qvm-remove -f e2e-l5-gwt
[rc=0]
All e2e-l5-* qubes removed cleanly.
=== QubesOS/qubes-core-admin-addon-whonix#32 live E2E end 2026-12-13T01:13:13Z ===
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/866c754bd8d5493279f533d9abaa2864783118da/proofs/QubesOS__qubes-core-admin-addon-whonix__32/logs/regressions-and-restore.log

</details>

<details><summary>Lint and formatting: pylint + black on 94a3dc3d</summary>

```text
$ head_sha=94a3dc3df92456281ad5876870fd11b782f996b9
$ PYTHONPATH=test-packages python3 -m pylint qubeswhonix
pylint: Command line or configuration file:1: UserWarning: 'Exception' is not a proper value for the 'overgeneral-exceptions' option. Use fully qualified name (maybe 'builtins.Exception' ?) instead. This will cease to be checked at runtime when the configuration upgrader is released.
pylint: Command line or configuration file:1: UserWarning: 'EnvironmentError' is not a proper value for the 'overgeneral-exceptions' option. Use fully qualified name (maybe 'builtins.EnvironmentError' ?) instead. This will cease to be checked at runtime when the configuration upgrader is released.


Report
======
131 statements analysed.

Statistics by type
------------------

+---------+-------+-----------+-----------+------------+---------+
|type     |number |old number |difference |%documented |%badname |
+=========+=======+===========+===========+============+=========+
|module   |1      |NC         |NC         |100.00      |0.00     |
+---------+-------+-----------+-----------+------------+---------+
|class    |1      |NC         |NC         |100.00      |0.00     |
+---------+-------+-----------+-----------+------------+---------+
|method   |11     |NC         |NC         |100.00      |0.00     |
+---------+-------+-----------+-----------+------------+---------+
|function |2      |NC         |NC         |100.00      |0.00     |
+---------+-------+-----------+-----------+------------+---------+



External dependencies
---------------------
::

    qubes 
      \-ext (qubeswhonix)
      \-vm (qubeswhonix)
        \-qubesvm (qubeswhonix)
        \-templatevm (qubeswhonix)



307 lines have been analyzed

Raw metrics
-----------

+----------+-------+------+---------+-----------+
|type      |number |%     |previous |difference |
+==========+=======+======+=========+===========+
|code      |194    |63.19 |NC       |NC         |
+----------+-------+------+---------+-----------+
|docstring |32     |10.42 |NC       |NC         |
+----------+-------+------+---------+-----------+
|comment   |44     |14.33 |NC       |NC         |
+----------+-------+------+---------+-----------+
|empty     |37     |12.05 |NC       |NC         |
+----------+-------+------+---------+-----------+



Duplication
-----------

+-------------------------+------+---------+-----------+
|                         |now   |previous |difference |
+=========================+======+=========+===========+
|nb duplicated lines      |0     |NC       |NC         |
+-------------------------+------+---------+-----------+
|percent duplicated lines |0.000 |NC       |NC         |
+-------------------------+------+---------+-----------+



Messages by category
--------------------

+-----------+-------+---------+-----------+
|type       |number |previous |difference |
+===========+=======+=========+===========+
|convention |0      |NC       |NC         |
+-----------+-------+---------+-----------+
|refactor   |0      |NC       |NC         |
+-----------+-------+---------+-----------+
|warning    |0      |NC       |NC         |
+-----------+-------+---------+-----------+
|error      |0      |NC       |NC         |
+-----------+-------+---------+-----------+



Messages
--------

+-----------+------------+
|message id |occurrences |
+===========+============+




------------------------------------
Your code has been rated at 10.00/10

$ black -l 80 --check qubeswhonix/__init__.py
All done! ✨ 🍰 ✨
1 file would be left unchanged.
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/866c754bd8d5493279f533d9abaa2864783118da/proofs/QubesOS__qubes-core-admin-addon-whonix__32/logs/unit-ci.log

</details>

Fixes QubesOS/qubes-issues#11308

Written with AI assistance.
