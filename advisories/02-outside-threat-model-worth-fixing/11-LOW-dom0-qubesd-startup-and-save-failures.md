# dom0: a bad name or a stray control character can stop `qubesd` from starting or saving

| | |
|---|---|
| **Severity** | LOW for every item |
| **Why this is not a security bulletin** | Most items need the dom0 user, or a management qube that was deliberately given Admin API rights, to supply the bad value. Two take their input from a qube, but they only interrupt device handling or an update run, and review placed them outside the bulletin folder as denial of service. |
| **How it was proven** | pytest against the real `qubes-core-admin` code: 7 tests fail before the fix and pass after. Not reproduced on the live Qubes lab. |
| **Hostile review** | Covered by the first and third reviews ([`verification/01`](../../verification/01-fable-5-2-adversarial-qsb-review.md), [`verification/03`](../../verification/03-fable-5-2-adversarial-did-and-vpn-review.md)). |
| **Fix** | [`qubes-core-admin.patch`](../../patches/qubes-core-admin.patch), [`qubes-core-admin-linux.patch`](../../patches/qubes-core-admin-linux.patch). **Strict-`git am`-verified successors (5 December 2026, `main` + `release4.3`):** commit 1/2 of [`pass2-unified/qubes-core-admin-main.patch`](../../patches/verified/post-saturation/pass2-unified/qubes-core-admin-main.patch) / [`-r43`](../../patches/verified/post-saturation/pass2-unified/qubes-core-admin-r43.patch) (identical `git patch-id` to commit 1/4 on `main`; `black`/`pylint` clean, `pytest` 40/39 passed) and [`pass2-unified/qubes-core-admin-linux-main.patch`](../../patches/verified/post-saturation/pass2-unified/qubes-core-admin-linux-main.patch) / [`-r43`](../../patches/verified/post-saturation/pass2-unified/qubes-core-admin-linux-r43.patch) (identical on `main`; the `release4.3` file validates `vmupdate` progress tokens and has no `PROGRESS_REPORTING` hunk, matching the 4.3.2 note below). |

> **Corrected 12 Dec: upstream status per patch.** Which fixes on this page went upstream, which are in end-to-end tests, and why the others were not sent: [unsent patches, 12 Dec](../../docs/not-sent-accounting-2026-12-12.md#3-f-per-patch-status-for-advisories-that-share-a-repository-with-a-submission).

## Plain-English summary

`qubesd` is the dom0 service that manages all qubes and stores their settings in one XML file. Two inputs it accepts today can leave it unable to load or save that file. A dotted name can stop it from loading the file until you repair it by hand. A stray control character only blocks saves while the bad value is set; the file on disk stays valid.

## What goes wrong

| What | Result of review |
|---|---|
| **A qube whose name contains a dot, used as GUI qube or audio qube, stops `qubesd` from starting.** Qube names may contain a dot, but the internal tag derived from the name may not. The bad state is saved and fails on the next start. | Confirmed: the save succeeds and the next load fails. Only the dom0 user or a holder of Admin API rights can set such a name. LOW. |
| **A vertical-tab or form-feed character in a text property breaks later saves while it is set.** The property check lets these two characters through, and the XML library refuses to write them. | Confirmed, LOW. Saves fail only while the bad value is in memory. The file on disk stays valid and no hand repair is needed. The review re-checked that tab, line feed and carriage return are fine. |
| **`qubes-dom0-update` reports success after a failed download** when progress reporting is on. | Real on upstream `main`, but **not in Qubes 4.3.2**: the code was added later and exists only from tag `v4.4.0`. Downgraded. |
| **A qube that offers block devices can describe a device as its own parent.** Looking that device up then recurses until Python gives up. Device events for that qube stop, and a qube with a device assigned from it cannot start. | The recursion is in the source. The reviewer did not reproduce the effect on `qubesd`. Denial of service only. |
| **A qube being updated can report "not a number" as its progress**, which can abort `qubes-vm-update`. | Source confirmed. The abort was not reproduced. Denial of service only. |
| **`qubes.ConnectTCP` reads a port with a leading zero as octal.** | Mechanism is right, but it only matters for policies that target dom0. Qubes use a different path that already rejects leading zeros. Downgraded. |
| **Very long digit strings and malformed parameters** raise unhandled errors in some API calls. | Confirmed, LOW. |
| **A backup passphrase containing terminal control bytes is silently shortened** because it is sent through a terminal in line-editing mode. | Confirmed, LOW. |

## Am I affected?

The update-status item, in dom0:

```bash
grep -c PROGRESS_REPORTING /usr/bin/qubes-dom0-update
```

`0` means your version does not contain that code. That is the expected result on Qubes 4.3.2.

## Who is affected

Found in `qubes-core-admin` at `525f223` and `qubes-core-admin-linux` at `27643ac`. The updated lab runs `qubes-core-dom0-4.3.53-1.fc41`.

## Fix and how it was tested

| Patch | Commit | Testing |
|---|---|---|
| [`qubes-core-admin.patch`](../../patches/qubes-core-admin.patch) | `5995681`, 13 files | 7 tests in `qubes/tests/test_security_hardening.py`. All 7 fail on the base commit and pass with the patch. Run again while this page was written. |
| [`qubes-core-admin-linux.patch`](../../patches/qubes-core-admin-linux.patch) | `723e642`, 3 files | [`patches/core-admin-evidence.md`](../../patches/core-admin-evidence.md) records the first version: 2 new tests fail before and pass after. |

The same `qubes-core-admin.patch` also carries the fix for the memory-manager stall described in [the dom0 denial-of-service advisory](06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md).

Open points from the reviews:

- Setting the *default* GUI qube or *default* audio qube to a dotted name is still not checked.
- The patch is one commit over 13 files. The first review called it not minimal and did not audit 9 of those files.
- The evidence file is short and has no test names or logs.
- Fixed after review: an earlier revision also rejected tab, line feed and carriage return in properties, which broke clients that pipe values in. The published revision accepts them again.

## Technical details

| Item | Location |
|---|---|
| Names allow a dot, tags do not | `qubes/vm/__init__.py:79` and `:211` |
| Property check | `qubes/__init__.py:438-439` |
| Update status | `dom0-updates/qubes-dom0-update:400`, added by commit `2954f3e` |
| Backup passphrase | `qubes/backup.py:236` |
| Block-device parent | `qubes/ext/block.py:277-278` |
| Update progress value | `qubes-core-admin-linux`, `vmupdate/qube_connection.py:344-347` |

Original first-pass audit notes: [`audit/phase1/core-admin.md`](../../audit/phase1/core-admin.md).

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A2 (memory-safe Python 3 / Admin API / Pillow PNG logic — `PC_CONTROLLED = 0` on tested paths and `0` command executions both pre-fix and post-fix)
- **What the proof shows:** In plain English: these `qubesd`, disposable-firewall, backup-restore, `qmemman`, and app-icon bugs live in Python 3 logic and XML/tag state, so they do not perform native memory writes on the tested Python/shell paths (`PC_CONTROLLED = 0` observed) or hijack `RIP`. `py_ast_boundary_check.py` across all 14 primary modules (`11,532` LOC) and 16 companion modules (`12,300` LOC) confirms **`0` `ctypes` pointer writes, `0` `eval`/`exec`/`compile`, `0` `pickle`/`marshal`, and `0` guest-interpolated `shell=True` calls**, while obscure-mechanism checks ([Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) `M10`/`M11`) confirm Jinja2 `autoescape=True` SSTI immunity, `lxml` external-entity (`XXE`) rejection, and `.bashrc`/`/proc/self/mem` symlink rejection in `appicons_create` (`13/13` adversarial `pytest` suites pass with `0` command executions and `PC_CONTROLLED = 0` pre & post).
- **Proof artifacts & recorded trace:** [`lane-13-core-admin-restore-dispvm.md`](../../verification/pc-control-proofs/proofs/lane-13-core-admin-restore-dispvm.md) (JSON verdict: [`lane-13-core-admin-restore-dispvm.json`](../../verification/pc-control-proofs/verdicts/lane-13-core-admin-restore-dispvm.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-13-core-admin-restore-dispvm/tests/run_test.py
  ```

