# dom0: a bad name or a stray control character can stop `qubesd` from starting or saving

A dotted qube name or a stray control character can leave the dom0 service that manages all qubes unable to start or to save its settings. Most of these inputs come from the dom0 user, so there is one thing to do: don't use a qube with a dot in its name as interface qube or audio qube.

These bugs are not security vulnerabilities under the Qubes threat model. Most need the dom0 user, or a management qube that was deliberately given Admin API rights, to supply the bad value. Two take their input from a qube, but they only interrupt device handling or an update run, which is denial of service. They are still worth fixing because a `qubesd` that cannot start or save stops all qube management.

| Status | 15 December 2026 |
|---|---|
| Severity | LOW for every item |
| Threat model | Outside. Most items need the dom0 user to supply the bad value. |
| Shown by | pytest against the real `qubes-core-admin` code: 7 tests fail before the fix and pass after. The "not a number" progress item was also reproduced on bare metal, with the `vmupdate` code of upstream `main`. The other items were not reproduced live. |
| Upstream | Pull request #250 covers the "not a number" item. The two patches of this repository were not sent. |
| Fix | Two patches in this repository, with verified successors |

## Plain-English summary

`qubesd` is the dom0 service that manages all qubes and stores their settings in one XML file. Two inputs it accepts can leave it unable to load or save that file. A dotted name can stop it from loading the file until you repair it by hand. A stray control character only blocks saves while the bad value is set. The file on disk stays valid.

## Am I affected?

The one check below is for the download-status item of `qubes-dom0-update`, the only item that is not in Qubes OS 4.3.2. In dom0:

```bash
grep -c PROGRESS_REPORTING /usr/bin/qubes-dom0-update
```

`0` means your version does not contain that code. That is the expected result on Qubes OS 4.3.2.

## Who is affected

The audit found the bugs at these commits:

| Component | Audited commit |
|---|---|
| `qubes-core-admin` | `525f223` |
| `qubes-core-admin-linux` | `27643ac` |

The updated test system runs `qubes-core-dom0-4.3.53-1.fc41`.

## What goes wrong

### A dotted name makes `qubesd` fail to start

`qubesd` fails to start after a qube with a dot in its name is used as interface qube or audio qube. Qube names may contain a dot, but the internal tag derived from the name may not. `qubesd` saves the bad state and fails on the next start.

The review confirmed it: the save succeeds and the next load fails. Only the dom0 user or a holder of Admin API rights can set such a name. Rating: LOW.

### A control character in a text property breaks later saves

A vertical-tab or form-feed character in a text property breaks later saves while it is set. The property check lets these two characters through, and the XML library refuses to write them.

The review confirmed it. Saves fail only while the bad value is in memory. The file on disk stays valid and no hand repair is needed. The review re-checked that tab, line feed and carriage return are fine. Rating: LOW.

### `qubes-dom0-update` reports success after a failed download

This happens when progress reporting is on. The audited `main` revision has this bug, but **not in Qubes OS 4.3.2**: the code was added later and exists only from tag `v4.4.0`. The review downgraded it.

### A block device can name itself as its own parent

A qube that offers block devices can describe a device as its own parent. Looking that device up then recurses until Python gives up. Device events for that qube stop, and a qube with a device assigned from it cannot start.

The recursion is in the source. The reviewer did not reproduce the effect on `qubesd`. It is denial of service only.

### A qube being updated can report "not a number" as its progress

That can abort `qubes-vm-update`. The review confirmed it in the source. On 12 December 2026 it was reproduced on bare-metal Qubes OS 4.3.2, with the `vmupdate` code of upstream `main` that pull request [#250][pr250] starts from. Two test templates were updated together, and one of them printed bad progress lines: `nan`, a line of spaces and values outside 0 to 100. In the terminal the run crashed on `nan` with `ValueError: cannot convert float NaN to integer`. In the output that the updater GUI reads, the line of spaces made the update of that template report failure. With the pull request both templates finished normally. The test ran the `vmupdate` modules from built packages through `PYTHONPATH`, with the progress lines supplied by a test hook, and did not run the updater GUI or a real package update ([proof][proof250]). It is denial of service only.

### `qubes.ConnectTCP` reads a port with a leading zero as octal

The mechanism is right, but it only matters for policies that target dom0. Calls between qubes use a different path that already rejects leading zeros. The review downgraded it.

### Long digit strings and malformed parameters

Very long digit strings and malformed parameters raise unhandled errors in some API calls. The review confirmed it. Rating: LOW.

### A backup passphrase with control bytes is silently shortened

A backup passphrase containing terminal control bytes is silently shortened, because it is sent through a terminal in line-editing mode. The review confirmed it. Rating: LOW.

## Fix and how it was tested

The `qubesd` fixes are commit 1 of the 4 in [`qubes-core-admin.patch`](../../patches/qubes-core-admin.patch), `1dd5be1`, which touches 13 files. It has 7 tests in `qubes/tests/test_security_hardening.py`. All 7 fail on the base commit and pass with the patch. They were run against `5995681`, an earlier revision of that commit, and the result was recorded on 30 November 2026.

[`qubes-core-admin-linux.patch`](../../patches/qubes-core-admin-linux.patch) has 2 commits, `93f2eed` and `dc6b7cb`, which touch 4 files. The first one fixes the update-status and progress items. The second shows the text of a file-copy error dialog in dom0 without markup. For `723e642`, an earlier revision of the first commit, 2 new tests fail before and pass after ([`patches/core-admin-evidence.md`](../../patches/core-admin-evidence.md)).

The same `qubes-core-admin.patch` also carries the fix for the memory-manager stall described in [the dom0 denial-of-service advisory](06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md).

### Verified successors

Both patches have successors that were verified with strict `git am` on 5 December 2026, for `main` and `release4.3`.

The first is commit 1/2 of [`pass2-unified/qubes-core-admin-main.patch`](../../patches/verified/post-saturation/pass2-unified/qubes-core-admin-main.patch) / [`-r43`](../../patches/verified/post-saturation/pass2-unified/qubes-core-admin-r43.patch). It has an identical `git patch-id` to commit 1/4 on `main`. `black` and `pylint` are clean, and `pytest` passed 40 tests on `main` and 39 on `release4.3`.

The second is [`pass2-unified/qubes-core-admin-linux-main.patch`](../../patches/verified/post-saturation/pass2-unified/qubes-core-admin-linux-main.patch) / [`-r43`](../../patches/verified/post-saturation/pass2-unified/qubes-core-admin-linux-r43.patch), identical on `main`. The `release4.3` file validates `vmupdate` progress tokens and has no `PROGRESS_REPORTING` hunk, which matches the 4.3.2 note above.

### Upstream

Neither patch was sent. The `qubes-core-admin` items need the dom0 user or a holder of Admin API rights, and the block-device recursion was not reproduced. The download-status code of `qubes-dom0-update` is not in 4.3.2.

One open pull request of this audit covers the "not a number" item: [qubes-core-admin-linux#250][pr250] takes only 0-100 as progress. The reasons for every unsent patch are in [unsent patches, 12 Dec](../../docs/not-sent-accounting-2026-12-12.md#3-f-per-patch-status-for-advisories-that-share-a-repository-with-a-submission).

### Open review points

Setting the *default* interface qube or *default* audio qube to a dotted name is still not checked.

The `qubes-core-admin` fix is one commit over 13 files. The first review called it not minimal and did not audit 9 of those files.

The evidence file is short and has no test names or logs.

One point was fixed after review. An earlier revision of the patch also rejected tab, line feed and carriage return in properties, which broke clients that pipe values in. The published revision accepts them again.

## Technical details

Names allow a dot and tags do not: `qubes/vm/__init__.py:79` and `:211`.

The property check is at `qubes/__init__.py:438-439`.

The update status is at `dom0-updates/qubes-dom0-update:400`, added by commit `2954f3e`.

The backup passphrase is handled at `qubes/backup.py:236`.

The block-device parent is at `qubes/ext/block.py:277-278`.

The update progress value is in `qubes-core-admin-linux`, at `vmupdate/qube_connection.py:344-347`.

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

A separate check asked whether a qube could take over the instruction pointer (`RIP`) of a program in this code, or make it run a command. No tested case did either, before or after the fix (`PC_CONTROLLED = 0` observed). That code is Python 3 logic with XML and tag state, and on the tested Python and shell paths it does no native memory writes. The check consists of standalone test harnesses and static analysis of the code and binaries. No live Qubes OS test was run for it.

<details>
<summary>What the check covered, the proof files and the command to re-run it</summary>

The check covers the Python code of `qubesd` and the disposable-firewall, backup-restore, memory-manager and app-icon code, which several pages share.

`py_ast_boundary_check.py` scanned all 14 primary modules (`11,532` LOC) and 16 companion modules (`12,300` LOC). It found `0` `ctypes` pointer writes and `0` `eval`/`exec`/`compile`. It also found `0` `pickle`/`marshal` and `0` guest-interpolated `shell=True` calls.

In the mechanism checks `M10`/`M11` ([Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md)), no tested template input executed code with Jinja2 `autoescape=True` (SSTI), and `lxml` rejected the tested external entities (`XXE`). In those tests `appicons_create` also rejected `.bashrc` and `/proc/self/mem` symlinks.

All `13/13` adversarial `pytest` suites pass with `0` command executions and `PC_CONTROLLED = 0`, before and after the fix.

The proof index files this result as Class A2 (memory-safe Python 3, Admin API and Pillow PNG logic): `PC_CONTROLLED = 0` on tested paths and `0` command executions, both before and after the fix.

The proof is [`lane-13-core-admin-restore-dispvm.md`](../../verification/pc-control-proofs/proofs/lane-13-core-admin-restore-dispvm.md), with its [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-13-core-admin-restore-dispvm.json). The classes and the mechanism matrix `M1` to `M12` are explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-13-core-admin-restore-dispvm/tests/run_test.py
```

</details>

## Corrections to this page

| Date | Correction |
|---|---|
| 12 December 2026 | The upstream status of the two patches was added. |
| 15 December 2026 | The page said that the "not a number" abort was not reproduced. A bare-metal run of 12 December had reproduced it and tested pull request #250. |

## Review records

<details>
<summary>The reviews and the first-pass audit notes (links)</summary>

First review: [`verification/01`](../../verification/01-fable-5-2-adversarial-qsb-review.md). Third review: [`verification/03`](../../verification/03-fable-5-2-adversarial-did-and-vpn-review.md).

The second-pass sweep of this folder, [`k9-fable.md`](../../verification/adversarial-review/second-pass/k9-fable.md), re-checked this page under "Advisory 04" and reproduced the dotted-name and control-character items with the real store on 4.3.53. It ran on Claude Opus 5.5 after Claude Fable 5.2 refused.

Original first-pass audit notes: [`audit/phase1/core-admin.md`](../../audit/phase1/core-admin.md).

</details>

[pr250]: https://github.com/QubesOS/qubes-core-admin-linux/pull/250
[proof250]: ../../proofs/QubesOS__qubes-core-admin-linux__250/README.md

Models used: review by Claude Fable 5.2 and Claude Opus 5.5, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.
