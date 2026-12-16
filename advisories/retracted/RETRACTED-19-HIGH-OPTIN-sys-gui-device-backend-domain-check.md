# Retracted: `sys-gui` device-policy claims (qubes-issues#11323)

**Retracted. No security impact was demonstrated.** A Qubes OS maintainer explained that both reported behaviors are intended, and the issue was closed as not applicable. Don't treat this page as an active advisory, and don't apply a device-policy "fix" based on it.

The file name keeps its old `HIGH` label, so a search for the old name still finds this page. The page moved here on 12 December 2026 from `advisories/02-outside-threat-model-worth-fixing/19-HIGH-OPTIN-sys-gui-device-backend-domain-check.md`, so that the ranked advisory folders list only active reports. The [retracted pages index](README.md) lists the others.

## What was claimed

[qubes-issues#11323](https://github.com/QubesOS/qubes-issues/issues/11323) reported two things in the device handling of the Admin API:

1. A missing authorization check on the `backend_domain` of a device.
2. An apparent bypass of `devices_denied` by automatic attachment.

## Why it was retracted

On 2 December 2026 the Qubes OS maintainer marmarek closed the issue as not applicable. He explained why neither point crosses the claimed security boundary:

1. The `sys-gui` setup in the report delegates full administrative control on purpose (`admin-global-permissions: 'rwx'`). A restricted interface qube should not be given permission to change devices at all. Use a limited policy for such a qube, and don't rely on a second, implicit backend check.
2. `devices_denied` guards against attaching a device manually in the UI by accident. It is not a general deny policy for automatic assignments or API callers. Its narrower behavior is intended.

The old unit tests identified these code paths, but they did not establish a vulnerability. Don't reopen this report without a new, independently verified trust boundary or a user-visible correctness regression.

## The old combined patch is withdrawn

The historical [`03-qubes-core-admin-firewall-restore-devices.patch`](../../patches/third-pass/03-qubes-core-admin-firewall-restore-devices.patch) changed both device behaviors that this page retracts. It is withdrawn, and the file under that name is now a placeholder without a diff. Don't revive its device-policy changes. A clean `git am` or an old passing test would not make them appropriate.

The old patch also touched unrelated firewall and restore problems. Those now have separate patches that were tested on their own, listed in the [patch index](../../patches/verified/core-python/README.md).

## What this retraction does not cover

A separate claim about `tag-created-vm-with` after a paranoid restore was assessed under [qubes-issues#11317](https://github.com/QubesOS/qubes-issues/issues/11317). [Its own page](RETRACTED-03-HIGH-paranoid-backup-restore-tag-escalation-and-dup-ip.md) retracts only the unassisted escalation chain. The narrower defects in tag and feature handling stay documented there and in [`02-MEDIUM`](../02-outside-threat-model-worth-fixing/02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md).

## Code execution: what was checked

No code execution was demonstrated, and the static check found none in the code it examined. The report concerned device-assignment validation in the Python Admin API. The static check `py_ast_boundary_check.py` reads the Python syntax tree. It found 0 native pointer writes and 0 uses of `eval` or `exec`. The analysis classifies the code as `Class A2`, Python device-extension logic, with `PC_CONTROLLED = 0`.

The [proof notes](../../verification/pc-control-proofs/proofs/lane-13-core-admin-restore-dispvm.md) come with a [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-13-core-admin-restore-dispvm.json). The [proof index](../../verification/pc-control-proofs/README.md) has the matrix of unusual mechanisms `M1` to `M12`. [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt) is the recorded run.

To run the proof from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-13-core-admin-restore-dispvm/tests/run_test.py
```

Models used: finding and verification by one Claude model and one Gemini model, one as hunter and one as verifier. The [third-pass ledger](../../verification/adversarial-review/08-third-pass-deep-hunt-ledger.md) records this pairing, with Claude Fable 5.2 or Opus 5.5 on one side and Gemini 4 Carbon or 4 Neon on the other. The ledger does not record which model did which step. Text by Claude Fable 5.2, with edits by Claude Opus 5.5.
