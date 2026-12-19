# Backup restore, disk tools and Salt updates: errors that are reported as success

Helper tools around backup restore, disk repair and dom0 updates say "done" when something went wrong. You may then trust a restore, a disk repair or an update check that did not actually complete. The fixes are patches. No setting changes this.

These bugs are not security vulnerabilities under the Qubes threat model. They are error-handling bugs in tools the dom0 user runs, and no qube gains access to anything. The untrusted restore qube can trigger one of them, which is why the review called that one borderline. They are still worth fixing because a security-focused system should not report success for work that failed.

| Status | 19 December 2026 |
|---|---|
| Severity | LOW |
| Threat model | Outside. No qube gains access to anything. |
| Shown by | pytest and sanitizer test harnesses around the changed code. Restores that accept missing data were also shown live, before and after pull request #545. |
| Upstream | A pull request merged on 19 December 2026 fixes one part. The rest was not sent. See [Upstream](#upstream). |
| Fix | Four patches in this repository. The Salt fix has no effect until its callers check the result. See [Fix](#fix-and-how-it-was-tested). |

## Plain-English summary

The affected tools are the paranoid-mode backup restore, `tar2qfile`, the GPT repair tool and the Salt updater of dom0. A path check in `qvm-template` and a few small clean-ups are listed with them.

## Who is affected

The audit found the bugs at these commits:

| Component | Audited commit |
|---|---|
| `qubes-core-admin-client` | `5b0fa85` |
| `qubes-core-agent-linux` | `573c5c0` |
| `qubes-linux-utils` | `a760ba7` |
| `qubes-mgmt-salt-dom0-update` | `320420b` |

## What goes wrong

### Paranoid-mode backup restore can skip its clean-up

If the temporary restore qube disappears, the restore raises an error that nothing catches, and the remaining clean-up steps do not run.

The review found it real, and easier to trigger than first described: the untrusted restore qube can cause it. But no qube is left running, and the pipe and lock end with the command. The review suggested this one could count as inside the threat model at LOW.

### `tar2qfile` exits with success on a corrupt archive header

The review found it real. `tar2qfile` runs in the untrusted backup qube, and dom0 does not check that the restore was complete, which is where the real fix belongs.

That missing check in dom0 was shown live on 12 December 2026. On bare-metal Qubes OS 4.3.2, `qvm-backup-restore --verify-only` accepted a backup without its `private.img`, and one with a corrupt firewall file. The stock client 4.3.36 exited 0, and a port of pull request #545 to the 4.3 branch exited 1. Paranoid mode was not part of that test ([proof][proof545]).

Later that day a second test ran in a Qubes OS 4.3.2 install in a virtual machine. The test removed the second data chunk from two uncompressed backups, one of the dom0 home and one of the private volume of a qube. The installed 4.3.36 client and upstream `main` both exited 0 on them and left incomplete data. `main` and the pull request ran from source trees through `PYTHONPATH`. With #545 alone the restore of the qube volume failed, and the restore of the dom0 home still exited 0. With a commit added to #545 that day, both restores failed. They still left the same incomplete data on disk. The commit makes the restore report the error. It doesn't change what gets written ([proof][proof545t]).

### The GPT repair tool exits with success after a read error

The tool also accepts partitions whose end lies before their start. The review found both real.

### The Salt dom0 updater reports a failed cache clean as success

The script reports success after a failed cache clean. The Python part mirrors upstream Salt, which ignores that result by design.

### `qvm-template` checks a key file path by its text prefix

It checks the prefix of the path text instead of the real location of the file. The review downgraded this one. The path comes from repository files that only dom0 root can write.

### Smaller clean-ups

`vm-file-editor` opens its log file read-only. `qubes.GetImageRGBA` leaves temporary files behind on error. `qubes.GetAppmenus` passes a user name through `eval`. A file name filter of `tar2qfile` accepted prefixes. None of them crosses a boundary.

## Fix and how it was tested

The before and after runs for the first two patches and the Salt patch are in [`patches/core-agent-admin-client-evidence.md`](../../patches/core-agent-admin-client-evidence.md).

[`qubes-core-admin-client.patch`](../../patches/qubes-core-admin-client.patch) has 2 commits. The first, `e602ba5`, is the clean-up fix on this page. It also carries the `qvm-template` path check and two changes this page does not cover. The second, `05b48e0`, strips the restore tags described on [page 02](02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md).

[`qubes-core-agent-linux.patch`](../../patches/qubes-core-agent-linux.patch) has 13 commits. Commits 1 to 9 fix `tar2qfile`, the small clean-ups, `qvm-template-repo-query` and the `gui-fatal` error dialog. Commits 10 and 11 are the firewall fixes described in [their own advisory](05-LOW-qubes-firewall-stop-and-restart-ip-leak.md), and commits 12 and 13 belong to [page 01](01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall.md) and [page 02](02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md). Earlier revisions were `1dc2f83`, followed by the firewall commit `6de1b6a`.

[`qubes-linux-utils.patch`](../../patches/qubes-linux-utils.patch) is the single commit `df332aa`. The 26 sanitizer checks that pass after the fix were recorded for `6541d3f`, an earlier revision ([`patches/qubesdb-linux-utils-evidence.md`](../../patches/qubesdb-linux-utils-evidence.md)).

[`qubes-mgmt-salt-dom0-update.patch`](../../patches/qubes-mgmt-salt-dom0-update.patch) is commit `7cf56a0`. 7 pytest cases pass after the fix.

### Verified successors

Newer verified patches of 5 December 2026 replace parts of these.

`tar2qfile` and the small clean-ups became commits 1-9 of [`pass2-unified/qubes-core-agent-linux-main.patch`](../../patches/verified/post-saturation/pass2-unified/qubes-core-agent-linux-main.patch) / [`-r43`](../../patches/verified/post-saturation/pass2-unified/qubes-core-agent-linux-r43.patch), with an identical `git patch-id`.

The Salt fix became [`pass2-unified/qubes-mgmt-salt-dom0-update.patch`](../../patches/verified/post-saturation/pass2-unified/qubes-mgmt-salt-dom0-update.patch), which is identical.

The GPT repair tool fix became commit 2/3 of [`p5-ipc-userspace/qubes-linux-utils-main.patch`](../../patches/verified/post-saturation/p5-ipc-userspace/qubes-linux-utils-main.patch) / [`-r43`](../../patches/verified/post-saturation/p5-ipc-userspace/qubes-linux-utils-r43.patch). It is a different patch from the older one, and its reviews are listed under Review records.

The paranoid-restore clean-up is probably superseded by the [verified paranoid-restore patch](../../patches/verified/core-python/11317b-qubes-core-admin-client-paranoid-restore-main.patch). The two are not identical, and the overlap was not checked.

### Upstream

One part is fixed upstream. marmarek merged [qubes-core-admin-client#545][pr545] into `main` on 19 December 2026, and the merge closed [qubes-issues#11402][i11402]. A restore now exits with an error if archive extraction or the data import process fails. But the import of a qube's volume catches its own errors, so when `tar` succeeds, a failed volume import is still only logged. No R4.3 package has the fix yet. The two live runs under `tar2qfile` above tested its versions of 12 December, which also bounded the scrypt parameters and the size of `qubes.xml` and checked for missing volumes. On 16 December the pull request was narrowed to extraction errors ([record][proof545r]).

The rest was not sent. The skipped clean-up gains nothing, because no qube is left running. The key path comes from files only dom0 root writes. `tar2qfile` runs in the untrusted backup qube, so its exit code can't be trusted anyway. The GPT repair fix is error handling in a dom0 tool. The Salt patch changes nothing as it stands, because all three callers ignore the new return value.

The reasons for every unsent patch are in [unsent patches, 12 Dec](../../docs/not-sent-accounting-2026-12-12.md#3-f-per-patch-status-for-advisories-that-share-a-repository-with-a-submission).

### Open review points

`qvm-template`: the new path check silently skips a key that is a symlink pointing outside the keys directory. If you use such a setup, check with `ls -l /etc/qubes/repo-templates/keys/` in dom0.

Salt: the patch makes the refresh step return a failure value, but all three callers ignore it, and the update check is then skipped.

One point is fixed. The first version of the patch made `qvm-template-repo-query` read only the first line of the mirror list. The current commit, `a4db205`, keeps the old split, and a test with mirrors on several lines passes.

`qubes-linux-utils`: six findings from the audit are not patched. One of them is a loop in `meminfo-writer` that can run past its buffer when `/proc/meminfo` is incomplete.

## Technical details

The restore clean-up is at `qubesadmin/backup/dispvm.py:367-380`.

The archive header check is in `qubes-core-agent-linux`, `qubes-rpc/tar2qfile.c:881-899`. The missing completeness check is at `restore.py:1595-1616` in `qubes-core-admin-client`.

The GPT repair code is in `qubes-linux-utils`, `gptfixer/gpt.c:683, 706`.

The Salt cache clean is in `update/dnf-cleancache` and `_modules/qubes_dom0_update.py`.

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

A separate check asked whether untrusted input from another qube could take over the instruction pointer (`RIP`) of a program, or reach hidden shell or delegate code execution. No tested case did, before or after the fix (`PC_CONTROLLED = 0`). The fold lists the components it covered. Findings in other components were not part of it. The check consists of standalone test harnesses and static analysis of the code and binaries. No live Qubes OS test was run for it.

<details>
<summary>What the check covered, the proof files and the command to re-run it</summary>

The check covers `qrexec` policy, U2F/CTAP, the USB proxy, Split-GPG2 and `gpg-sign`, `fwupd`/`jcat`, `qubes-pciback.sh`, `split-ssh`, the PDF and image converters, `qubes-manager`, opt-in YubiKey PAM (`bin/yk-auth`), and Salt/Ansible/AEM.

`elf_cfg_check.py --assert-zero-indirect-calls` found `0` dynamic indirect calls or jumps across all 11 C boundary functions (`qubes-gpg-signer`, `libjcat`, `input-proxy`, `parse_socket_ident`, `qfile-dom0-unpacker`, `tpm_pcr_extend`).

`py_ast_boundary_check.py` scanned 249 Python files (`91,373` LOC). It found `0` `eval`/`exec`/`pickle` and `0` `CFUNCTYPE` callbacks. All 24 shell scripts have `0` `eval` calls.

In the mechanism suite `M9`/`M10` ([Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md)), none of the tested Shellshock, `LD_PRELOAD` or GraphicsMagick `msl:`, `ephemeral:` and `-write` inputs had an effect. Neither did the tested `-oProxyCommand=`, `--checkpoint-action=` and Qt/GTK markup-link inputs.

`22/22` `pytest` and `8/8` C `pc_guard` suites pass with `PC_CONTROLLED = 0`.

The proof index files this result as Class A1 / Class A2. It counts `0` indirect calls across 11 C boundary functions, `0` `eval` across 24 shell scripts and `0` dynamic-code sinks across 249 Python files / 91,373 LOC, with `PC_CONTROLLED = 0` before and after the fix.

The proof is [`lane-15-qrexec-u2f-gpg2-frontiers.md`](../../verification/pc-control-proofs/proofs/lane-15-qrexec-u2f-gpg2-frontiers.md), with its [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-15-qrexec-u2f-gpg2-frontiers.json). The classes and the mechanism matrix `M1` to `M12` are explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-15-qrexec-u2f-gpg2-frontiers/tests/run_test.py
```

</details>

On this page the check covered the Salt updater only. The GPT repair tool is part of the check on [page 17](17-INFO-qubesdb-daemon-cleanup.md#program-counter-pc--rip-control-proof--verification), and the backup-restore code part of the one on [page 21](21-LOW-dom0-appicons-path-traversal.md#program-counter-pc--rip-control-proof--verification). The fold of this check does not list `tar2qfile` or the shell helpers of the small clean-ups.

## Corrections to this page

An earlier claim about Qubes OS R4.2 was never checked and has been removed.

An earlier claim that validation in the GPT repair tool disappears in release builds was hypothetical: no build file sets that option.

On 12 December 2026 the upstream status per patch was added.

On 15 December 2026 two statements were corrected. The page said that no restore of an incomplete backup was shown live, and it listed a `qvm-template-repo-query` problem that the current patch no longer has.

## Review records

<details>
<summary>The reviews and the first-pass audit notes (links)</summary>

Second review: [`verification/02`](../../verification/02-gemini-4-carbon-c-boundary-review.md). Third review: [`verification/03`](../../verification/03-fable-5-2-adversarial-did-and-vpn-review.md).

The second-pass sweep of this folder, [`k9-fable.md`](../../verification/adversarial-review/second-pass/k9-fable.md), re-checked this page under "Advisory 05". It ran on Claude Opus 5.5 after Claude Fable 5.2 refused.

The newer GPT repair patch was reviewed by Fable and Gemini. The verified paranoid-restore patch is `11317b` in [the index](../../patches/verified/core-python/README.md).

Original first-pass audit notes: [`audit/phase1/core-agent.md`](../../audit/phase1/core-agent.md), [`audit/phase1/linux-utils.md`](../../audit/phase1/linux-utils.md), [`audit/phase2/admin-salt.md`](../../audit/phase2/admin-salt.md).

</details>

[pr545]: https://github.com/QubesOS/qubes-core-admin-client/pull/545
[proof545]: ../../proofs/QubesOS__qubes-core-admin-client__545/README.md
[proof545t]: ../../proofs/QubesOS__qubes-core-admin-client__545-truncated-chunks/README.md
[proof545r]: ../../proofs/QubesOS__qubes-core-admin-client__545-rework/README.md
[i11402]: https://github.com/QubesOS/qubes-issues/issues/11402

Models used: review by Claude Fable 5.2, Claude Opus 5.5 and Gemini 4 Carbon, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.
