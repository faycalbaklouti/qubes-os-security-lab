# ENTRY-UPDATES-20261217: findings and leads

Internal lane record for the verifier ENTRY-UPDATES-20261217-ver. Claude Opus 5.5, 17 Dec 2026. Nothing was queued, posted or mailed.

No new security finding. One lead (LX-01) widens an already reported and mailed issue to a second kernel branch that R4.3 offers. One non-security note (N-01) is for the tracker. The update path into dom0 gave no lead: every handler that takes UpdateVM input either has an earlier line-level record or held up when read now (INVENTORY.md rows U07, U10, U11, U14, U16, U17, U18, U21, U22).

## LX-01 (lead): the EXP-U69-01 netback race is also in R4.3's 6.12 kernel

EXP-U69-01 (mailed to security@xenproject.org on 17 Dec at 19:42:06Z, Message-ID `<email>`) is a teardown race in xen-netback. A zerocopy completion can call `wake_up()` on the dealloc wait queue of a queue that was already freed. The mail names Linux 6.18.66-2, 6.18.68 and 7.3.9. R4.3 also ships `kernel-612` and `kernel-612-qubes-vm` (6.12.118-1 in current, 6.12.122-1 in current-testing), and that branch carries the same code.

**Security grounds** (the same as EXP-U69-01, applied to the 6.12 branch).
- Attacker: the kernel of a compromised qube whose packets its net qube forwards to another qube. It controls its own traffic and its frontend's xenbus state, so it can disconnect and reconnect its vif when it likes.
- Boundary: qube to net qube kernel, for a net qube (for example sys-firewall) that runs the 6.12 VM kernel.
- Preconditions: two opt-ins, inter-qube forwarding (the documented rule) and the user selecting the 6.12 VM kernel for that net qube. The RX thread must also be preempted between two statements, which the attacker can't force.
- What was shown: the six functions on the path are byte-identical in v6.12.122 and v6.18.68. The signed `kernel-612-modules-6.12.122-1`, from which `kernel-612-qubes-vm` builds the VM's `modules.img`, ships `xenvif_skb_zerocopy_complete()` as `lock decl` followed by a tail call to `__wake_up` with no RCU read-side call, exactly as in the signed 6.18.68-1 control. The shipped 6.12.122 build uses full preemption with preemptible RCU (`CONFIG_PREEMPT=y`, `CONFIG_PREEMPT_RCU=y`), and the VM default kernel options set no `preempt=`, so the window EXP-U69 measured exists the same way. The use-after-free itself was shown by EXP-U69 on 6.18.66-2 and 6.18.68 (bare metal and a Xen test system, test-only delay); it was not run on 6.12.

**Evidence tier.** Source comparison (`logs/lx01-source-compare.txt`: sha256 of each function at both tags, all identical) plus disassembly of the real signed packages (`logs/lx01-binary.log`, `logs/lx01-func-kernel-612-modules-6.12.122-1.txt`, `logs/lx01-func-kernel-modules-6.18.68-1.txt`; signatures `digests signatures OK` with the Qubes 4.3 key `7f3fada4`) plus the shipped build configuration (`logs/lx01-config.log`, `logs/kconfig-preempt.txt`). No live run on 6.12: no delay arm, no crash shown on this branch.

**Duplicate search.** `JUDGE-QUEUE/done/EXP-U69-netback-zc-mail.md` (sent; the mail text `EXP-U69/finding-01/planned/mail.txt` has no mention of 6.12); `docs/submissions.md` (tracker): no netback zerocopy entry; JUDGE-QUEUE `items`, `claimed`, `done`, `held`: only `EXP-U69-netback-zc-mail`; tracker proof `torvalds__linux__xen-netback-zerocopy-teardown` names 6.18 and 7.3 only; no lane record names 6.12 for this race (`grep -r xenvif_skb_zerocopy` over the lane records). Not a duplicate. It adds an affected version to an existing report.

**Proposed kind:priority.** The same as EXP-U69-01, `sec:low`. Under the Qubes rules it's a crash of a net qube in an opt-in configuration, so it isn't a QSB candidate.

**Suggested handling (nothing queued).** If the Xen security team answers the EXP-U69 mail, the reply can add that Linux 6.12.y (6.12.122) has the same code, and that Qubes R4.3 offers it as `kernel-612`. A live arm on 6.12 can reuse EXP-U69's bare-metal harness (`EXP-U69/finding-01/poc/`) with `kernel-612-qubes-vm` in the throwaway net qube and a 6.12.122 `xen-netback.ko` built with the same test delay. That needs a dom0 package install under `/root/e2e/LOCK` on perf2bm or perf3bm. It wasn't done here, because the decisive fact for an affected-version claim, identical code in the shipped binary, is shown, and aws3 and aws4 didn't answer ssh at 19:31Z.

## N-01 (non-security note, tracker only): `kernel-612` lacks the xenbus early-hotplug deadlock fix

**What.** On `stable-6.12` (6.12.122-1), the Qubes patch `0001-xen-xenbus-better-handle-backend-crash.patch` (Marek Marczykowski-Górecki, 9 Oct 2025) makes `xenbus_dev_changed()` unregister a device when `backend_id != dev->otherend_id`, without checking that `dev->otherend` is set. `stable-6.18` carries the upstreamed version (Juergen Gross, Feb 2026) plus `0001-xen-xenbus-check-otherend_id-only-after-it-has-been-.patch` (commit `3264fe2`, "Fix rare deadlock on early xenbus device hotplug", cherry-picked from `main` `6e12581`, 1 Aug 2026). That patch describes what goes wrong: a xenstore watch that fires before `xenbus_read_otherend_details()` sees the still-zero `otherend_id` as a reset, calls `device_unregister()`, and deadlocks against the probe running from module init. Upstream v7.3.9 has the guarded check (`drivers/xen/xenbus/xenbus_probe.c:683-685`), which is why `main` reverted its copy (`6a70e71`). Upstream v6.12.122 has no backend-crash handling, so `kernel-612`'s only version of this code is the older Qubes patch. The same comparison exists there unguarded, and `stable-6.12` has no commit with the fix.

**Security grounds.** None. No attacker crosses a boundary: the watched `device/` nodes of a frontend are written by the toolstack and by the frontend itself, and a backend domain can't write them. The effect is a rare hang while a frontend device is probed (for example at module load while a backend restarts). Reliability only.

**Evidence tier.** Source: the patch files on each branch, the branch histories and upstream v7.3.9 (`logs/n01-xenbus.txt`). Not run.

**Duplicate search.** Anonymous GitHub search `repo:QubesOS/qubes-issues xenbus deadlock hotplug` gave one item, qubes-issues#4042 (closed, "sys-usb dies on suspend/un-suspend", unrelated). No match in `docs/submissions.md` or the tracker.

**Proposed kind:priority.** `bug:low`, tracker only (found by code analysis, no user report; non-security submissions are stopped since 14 Dec). The fix would be to replace the `stable-6.12` patch with the two `stable-6.18` patches, as `stable-6.18` did in `faa16fd` and `3264fe2`.

## Known items this lane touched again (not re-reported)

| Item | Where it stands | This lane |
|---|---|---|
| EXP-U1-01: R4.3 dom0 accepts packages signed by any key in its RPM database, including the 4.3 unstable key that `qubes-release` `%posttrans` imports | qubes-qubes-release#38 open; qubes-core-admin-linux#254 merged on `main` only | re-read `%posttrans` on both branches (INVENTORY U09) |
| H08-01 (tracker advisory 25): the UpdateVM's repository name picks the template key | known | T03 |
| EXP-U1b-01: symlinks in template packages | QubesOS/qubes-core-admin-client#546 open | T04 |
| EXP-U38-01 / DOM0-BOM-03: Template Manager renders the UpdateVM's description as Qt rich text | known (`sec:mid` proposed by EXP-U38) | T07 |
| EXP-U72-ver-N1: the major-Xen-upgrade check reads UpdateVM-chosen file names | tracker only | U13 |
| EXP-U72 note: `main`'s dom0 agent path sets no `excludepkgs = qubes-template-*` | tracker only | C02 |
| EXP-U1-02: parallel `qubes.ReceiveUpdates` calls bypass the size limit on 4.3.26 | fixed on `main` by #254 (U02) | U02 |

## Rows reviewed now that held up (why)

- **U07 `createrepo_c`:** it runs only after every received file passed `rpmcanon` and `rpmkeys -K`, at `qubes-receive-updates:130-137` and `:152-159`. Any failure before it calls `dom0updates_fatal()`, which removes `updates/rpm` and exits.
- **U10, U11 repository definitions:** every dom0 and template repository has `gpgcheck = 1` and a local `file://` key. The unstable dom0 repository uses the unstable key. Each template repository has one key. The template repo file is group-writable by `qubes`, the trusted dom0 user.
- **U14 errors file:** the file only ever receives the qrexec-validated domain name, file names that matched `package_regex` (`[A-Za-z0-9._+^~-]`), `repr()` of the `rpmkeys` output bytes, and subprocess exit statuses. The unpacker's own messages go to the caller's stderr, not to dom0's terminal.
- **U16 `qubes-agent-version`:** the template-reported value only goes into `awk 'BEGIN {exit !(ARGV[1] < ARGV[2])}'` and picks between two download paths. Both run in the UpdateVM and end in the same receive checks.
- **U17 daily check:** dom0 uses only the UpdateVM's exit code (100 or 0) to set the boolean `updates-available` and the `last-updates-check` time. An UpdateVM can always withhold updates or claim some exist, by design.
- **U18 reboot check:** it reads the install times of installed, signed packages from dom0's RPM database and sets a dom0 feature. There is no UpdateVM input.
- **U21 `qubes-dist-upgrade`:** it reads only the UpdateVM's exit code for `command -v dnf`. The keys it imports are dom0 files installed by signed `qubes-release` packages.
- **U22 `qubes-export-repo-keys`:** it passes through only repository-selection options, collects `gpgkey` URLs of sections with `enabled = 1`, accepts only readable `file://` paths and exits with an error when none remain. `rpmkeys --import` reads every armored block of the concatenated file.
- **T01 search output:** `url`, `summary` and `description` get only an ASCII check. But `run_service(filter_esc=True)` adds `qrexec-client -t -T`, and `do_replace_chars()` turns every byte outside printable ASCII into `_`, except tab, newline, CR, backspace and bell. So `qvm-template info` and `search` print no escape sequences. CR and backspace pass, as they do for every `qvm-run` output.
- **K3 `kernel-612`:** 76 Xen-path commits in `v6.12..v6.18.68` carry a Fixes, CVE, XSA or stable tag. 72 are in `v6.12.122`. The other 4 fix code that 6.12 doesn't have, or are objtool annotations (`logs/compare612-summary.txt`). All 21 XSA- or CVE-tagged ones are present: XSA-465, 466, 482, 485, 487, 526, 527, 528, 531, 532, 544, 545, 546, 547, a later netfront fix that cites XSA-391, and CVE-2024-53071. The full back-end diff between the tags (77 lines added, 142 removed, 15 files) and the front-end diff (6 lines) are refactors, API renames, removed dead code and one feature (`xen_swiotlb_direct_map_resource`). So the line-by-line reviews of the 6.18 Xen drivers (s3b, EXP-U69) carry over to 6.12.122. The Qubes patch sets differ only in non-security patches (N-01, asus-wmi, rust-fixup, iwlwifi). Upstream support for 6.12 runs to December 2028 (kernel.org).
- **K4 `stable-6.6`, `stable-6.1`:** neither ships for a supported release. R4.2 ended on 2026-06-21 (doc.qubes-os.org supported-releases page). No R4.3 fc41 repository has `kernel-66` or `kernel-61`, and R4.2's last builds were 6.6.142-1 and 6.1.175-1 on 15 Jun 2026 (`logs/yum-kernels-newest.txt`). So the backport check the brief asks for applies to no shipped build. The patch-set comparison is kept for the record (`logs/kpatches.out`).
