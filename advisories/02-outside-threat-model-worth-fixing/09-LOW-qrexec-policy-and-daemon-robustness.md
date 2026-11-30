# qrexec: an interrupted policy save can block all inter-qube calls, plus smaller robustness bugs

| | |
|---|---|
| **Severity** | LOW. An earlier MEDIUM label and "in threat model" placement were rejected by two reviews. |
| **Why this is not a security bulletin** | No untrusted qube can trigger the main item: it needs someone who is already allowed to replace policy, which Qubes treats as equal to dom0. The other items affect only the calling qube's own connection. |
| **How it was proven** | Python and C regression tests, failing before the fix and passing after. One item was also seen on the live Qubes 4.3.2 lab. |
| **Hostile review** | Covered by the first and second reviews ([`verification/01`](../../verification/01-fable-5-2-adversarial-qsb-review.md), [`verification/02`](../../verification/02-gemini-4-carbon-c-boundary-review.md)). |
| **Fix** | [`patches/qubes-core-qrexec.patch`](../../patches/qubes-core-qrexec.patch). Review points are still open. |

## Plain-English summary

qrexec is how qubes talk to each other and to dom0, under rules kept in policy files. The tool that saves a policy file writes a temporary file into the live policy folder first. If that save is interrupted, for example by a full disk, the temporary file stays behind. Its name is not a valid policy file name, so the loader refuses the whole folder and every qube-initiated call is denied until someone removes the file in dom0.

It fails safe: calls are denied, not allowed. It is a reliability problem.

## What goes wrong

| What | Result of review |
|---|---|
| **An interrupted policy save leaves a file that blocks all policy loading.** | Real, but it fails closed and needs an authorised policy change plus a crash. Not attacker-triggerable. LOW. |
| **A qube can name itself as the target using its UUID** and get past the "no calls to yourself" check. | The qube only reaches itself, where it already runs. LOW. |
| **A dom0 helper crashes on a service name longer than 255 bytes.** | Needs a dom0 policy that allows arbitrary service names to dom0, which no default policy does. Only the helper for that one call dies. LOW. |
| **A policy helper killed by a signal leaves its slot occupied.** After 256 of those, that qube's calls are refused. | Affects only the calling qube's own daemon. LOW. |
| **`qrexec-policy-exec --path` crashes** with an error instead of evaluating. | A dom0 command-line bug, not a security issue. Seen live on `qubes-core-qrexec-dom0-4.3.15-1.fc41`: [`traces/01`](../../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt), lines 207-210. |
| **Smaller C defects:** an off-by-one read in an error message, a wrong `free` in a function nothing calls, closing an unset descriptor. | Not reachable by a guest, or dead code. LOW. |

The second review also found two things in qrexec that the first audit missed, both LOW: a pointer that is not reset between two attempts to read a policy answer, and a blocking dom0 dialog that a qube can cause by announcing an old protocol version, which holds up that qube's own daemon and lets it pop up dialogs on the dom0 desktop. This page does not claim the patch fixes those.

## Who is affected

Found in `qubes-core-qrexec` at `662cbf0` (version 4.4.2). The updated lab dom0 has `qubes-core-qrexec-dom0-4.3.15-1.fc41` installed. An earlier claim about Qubes R4.2 was never checked and has been removed.

## Fix and how it was tested

[`patches/qubes-core-qrexec.patch`](../../patches/qubes-core-qrexec.patch) (commit `4e82dcd`, 18 files). The temporary file now gets a name the loader ignores and is removed on failure.

[`patches/qrexec-evidence.md`](../../patches/qrexec-evidence.md) records the first version (commit `f54d351`): the new C harness goes from 1 of 7 and 1 of 3 passing to 7 of 7 and 3 of 3, and the 7 new policy tests go from failing to passing. The full suite has the same 5 failures before and after the change. The first review ran the policy tests again and they passed. The published patch is a later revision.

Open points from the reviews:

- The temporary file name is the same for every save of a given policy file. Two saves of the same file at the same time can remove each other's temporary file. The second review recommends a unique name per writer.
- The patch also rewrites how an "ask" rule works out its target. The first review said this needs upstream review. The second found that UUID-style targets reach the confirmation dialog in a form it cannot display, and that a call to the qube itself is still offered in the dialog before being refused.

## Technical details

| Item | Location |
|---|---|
| Temporary policy file | `qrexec/policy/admin.py:242-251` |
| UUID self-target | `qrexec/policy/parser.py:787-789` |
| Long service name | `daemon/qrexec-daemon-common.c:577-579` |
| Slot leak | `daemon/qrexec-daemon.c:821-823` |
| `--path` crash | `qrexec/tools/qrexec_policy_exec.py:247` |

Original first-pass audit notes: [`audit/phase1/qrexec.md`](../../audit/phase1/qrexec.md).
