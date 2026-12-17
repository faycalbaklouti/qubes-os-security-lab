# Fact sheet for docs.patch (CORRECTIONS-20261217)

The patch updates three tracker advisory pages whose upstream state and test results fell behind the facts. Only the outdated lines change. Every claim below was checked on 17 December 2026 against the source named.

## Page 87 (qubes-ansible, restored disp-mgmt qube gets root)

- QubesOS/qubes-ansible#60, "proxy: always create a new management disposable [sec:low]", was opened by us on 2026-12-16T20:49:44Z and is open, with no comments or reviews (GitHub snapshot of 00:35 UTC, 17 Dec). It changes only `qubes_proxy.py` and `tests/qubes/test_proxy.py`: the policy helper change of the first patch is not in it.
- Its tag `sec:low` follows the priority verdict of 16 Dec (optional dom0 package, restore of an untrusted backup, then a dom0 play for that target). The Salt twin keeps `sec:mid`: QubesOS/qubes-issues#11412 and QubesOS/qubes-mgmt-salt#50 are open and tagged `sec:mid` (tracker docs/submissions.md, 17 Dec 01:03 UTC).
- The proof folder proofs/QubesOS__qubes-ansible__unique-mgmt-dispvm/ now holds the run for the pull request (README at tracker commit dc9003ad). A backup holding an app qube `disp-mgmt-work` was restored with `qvm-backup-restore --paranoid-mode` (`RESTORE_RC=0`). The play then ran with 1.4.3 as shipped, main, the branch, and main again, on bare-metal Qubes OS 4.3.2. With 1.4.3 and main, the restored qube's own `qubes.AnsibleVM` service logged `archive received from dom0`, `example_var: from-the-inventory` and `id -u in work over qubes.VMRootShell: 0`. With the branch, a new disposable `disp-mgmt-work-4488c0b1` ran the play, no root shell was granted, and the restored qube's log got no new entry. All 18 tests in `tests/qubes/test_proxy.py` pass on the branch.
- The first run's logs are still in the same folder (`logs/h1-arm2-patched.log` has `disp-mgmt-target-140acf41`; the planted qube there was made with `qvm-create`).
- The pull request's diff removes the `Lookup for dispvm_mgmt` and `Found dispvm` debug lines and keeps `Creating dispvm {name}`.
- In the second run a plain `qvm-ls --raw-data --fields NAME,CLASS,STATE` listed `disp-mgmt-work|AppVM|Halted` (`logs/fix-extra.log`). No log checks the `internal` feature of the restored qube.
- Neither run's play used an Ansible Vault file (the only "vault" in the logs is a split-gpg qube name).

## Page 67 (xenvbd, live sector-size change leaks Windows qube memory)

- The report to the xenvbd maintainers went to win-pv-devel on Wed, 16 Dec 2026 20:14:10 +0000, archived at https://lists.xenproject.org/archives/html/win-pv-devel/2026-12/msg00083.html ("xenvbd: raising sector-size on a live disk can leak guest pages to the backend"). It has no patch; it describes three changes in words and proposes the first one in the form "keep sector-size and physical-sector-size from the first connect for the lifetime of the frontend". No reply yet.
- QubesOS/qubes-issues#11420, "Windows qube can leak memory to its block device provider [sec:mid]", was opened on 2026-12-16T21:13:29Z.
- The proof README (proofs/xenproject__xenvbd__live-sector-size-memory-leak/README.md, section "The reference change", tracker commit 1e742f68) lists the three parts: read the two sector sizes only while connecting and keep reading `sectors` on watch events; fail a read or write whose blocks need more bytes at the current sector size than its data buffer has; return failure in release builds when the scatter-gather index reaches the end of the list. Build 9.1.0.301 (all three) ignored the new value and every write and read completed at the right offset. With the reference change, complete or partial, the scan found no bytes the test hadn't written. 9.1.0.302 (parts 2 and 3) and 9.1.0.303 (part 3) failed the requests after the change. Normal-use checks of 9.1.0.301: disks starting at 4096 and 512-byte sectors, the system disk and qrexec, online resize from 64 to 96 MiB, and Driver Verifier on xenvbd.sys in two runs. Part 1 of the test build reads the sizes in XENVBD_PREPARED, which the frontend passes again after suspend and resume, so a reconnect would still take a new size; the lifetime variant wasn't built.
- The reference change touches ring.c too, so the old claim "with no change to how the driver retries requests" is not repeated.

## Page 34 (Whonix onion-grater, sdwdate, qubes-whonix)

- Whonix/onion-grater#15 (issue, opened 2026-12-11T20:32:49Z, open, `sec:mid`) reports the HS_DESC exposure under the four opt-in profiles that allow it (40_bisq, 40_cwtch, 40_haveno, 40_onionshare).
- Whonix/onion-grater#16 (pull request, opened 2026-12-11T21:48:48Z, open, `sec:mid`) fixes it: a remote client gets upload events only for services it added with ADD_ONION and lookup events only for addresses it fetched with an HSFETCH that Tor accepted. Its diff has no `own-onions-only` option and doesn't touch `DisableNetwork`, unlike the page's verified patch.
- docs/submissions.md lists no other issue or pull request of ours for this page's findings (the closed anon-gw-anonymizer-config#10 and #11 were about the default profile's `apparmor-profiles` key).
