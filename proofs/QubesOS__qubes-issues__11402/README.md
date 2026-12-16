# qubes-issues#11402: a restore that can't extract one archive still exits 0

Issue: https://github.com/QubesOS/qubes-issues/issues/11402. Fix: https://github.com/QubesOS/qubes-core-admin-client/pull/545.

`qvm-backup-restore` reports success when the inner tar of one archive fails. This run shows it with a real backup and the stock client. The earlier bare-metal record of the PR kept only the last four output lines of each command, so the error lines were not in it.

## What was run

Script: `run-11402.sh`. Output: `run.log`. The log is unedited except for one cut: the names of the other qubes on the test system, which `qvm-backup` lists as not selected.

1. Create an AppVM, set its firewall to the single rule `action=drop`, and back it up with `qvm-backup`.
2. Make two copies of the backup with [`craft545.py`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/62208869ab45a66dab3aa808c10ffb7f7e4495b7/proofs/QubesOS__qubes-core-admin-client__545/raw/craft545.py): one repacked with the original contents, and one whose `firewall.xml` archive is a file that isn't a tar archive, encrypted with the same passphrase.
3. Run `qvm-backup-restore --verify-only` and then a full restore with `--rename-conflicting` on each copy, and read the firewall rules of the restored qube.

## Result

| Backup copy | `--verify-only` | Full restore | Rules of the restored qube |
|---|---|---|---|
| repacked, original contents | `-> Done.`, exit 0 | `-> Done.`, exit 0 | `action=drop` |
| `firewall.xml` archive not a tar file | `-> Done.`, exit 0, no error line | "Failed to set firewall" and "ERROR: unable to extract files ... tar: This does not look like a tar archive", then `-> Done.`, exit 0 | `action=accept` |

So the restore prints the failure but ends with exit code 0, and the restored qube has the default rule instead of the one that was backed up. `--verify-only` reports nothing, because it checks and decrypts the qube archives but doesn't unpack them.

## Environment

Qubes OS 4.3.2 dom0 running in KVM with the stock client packages, version 4.3.36-1 (`rpm -V` clean before and after). The log lists the other package versions. KSM was off in dom0 and on at the KVM host, and nothing here depends on timing or memory. The test qube and all files were removed afterwards.

Not covered: a broken archive of another kind (for example a private volume), and bare metal for the full restore. The bare-metal record of the PR covers `--verify-only` for the same kind of copy.

Models used: verification by Claude Fable 5.2, text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.

<!-- models: QubesOS/qubes-issues#11402 -->
## Models used for each step of QubesOS/qubes-issues#11402

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown |
| verification | Claude Opus 5.5 (12 Dec, QubesOS/qubes-core-admin-client#545 record); the 14 Dec run of these exact steps by Claude Fable 5.2 (proof README) |
| review | earlier pre-posting review unknown (RESUBMIT-ATTRIB); this lane's council: round 1 plan critique by GPT 6.3 Astra (failed) and Gemini 4 Neon, which answered, round 2 cut-only edits and reader by GPT 6.3 Astra, title reader Gemini 4 Neon |
| text | Claude Fable 5.1 (clean-context writer, prose_writer.py), cut-only edits by GPT 6.3 Astra (council); fact sheet, plan, small author fixes and restorations by Claude Opus 5.5 (this lane) |
| kind judgement | Claude Opus 5.5 and GPT 6.3 Astra (SEC-KIND-SWEEP-20261214, as that lane is configured; kept bug:low) |
<!-- /models: QubesOS/qubes-issues#11402 -->
