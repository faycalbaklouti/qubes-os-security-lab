# Responses, round 1 (plan), QubesOS/qubes-core-admin#1021

Author: anthropic/claude-fable-5-2. Critics with a valid answer: openai/gpt-6.3-astra (G),
ai-gateway/gemini/gemini-4-neon (N), anthropic/claude-opus-5-5 (O).

Choice after the round: none of the plan's options. The plan's option A (the current head) changes
the detach path. The mode check moves into the required-device loop of `templates/libvirt/xen.xml`;
`block.xml` stays as on main. New tree eaa15f82, parent d6f47cb4 kept.

## Blocking

N1, G1. Detach regression of the current head: accepted and reproduced
(`PR-1021/evidence/detach_probe.out`, the module's own fixtures). On 5a27130c, detaching a device
that was attached writable reads the backend's mode from QubesDB, renders `<readonly />` if the
backend has switched to mode r since, and raises `jinja2.exceptions.UndefinedError` when the
backend's QubesDB handle is None, after the cache entry was cleared and before `detachDevice()`.
On main none of the three happens. Fixed in the owner of the start-time path: three lines in the
required-device loop of `xen.xml` set `read-only=yes` in a copy of the options when the device's
mode is r. `block.xml` is untouched, so attach and detach render as on main (same probe on the new
tree equals main).

N1 (guard in `block.xml` keyed on an explicit `read-only`) and N2 (refuse at `domain-pre-start`):
rejected. `PR-1021/evidence/alias_probe.out` shows that `DeviceAssignment.clone()` shares the
options dict when it isn't empty, and hot attach writes `read-only` into it. A stored `read-only=no`
is therefore not always the administrator's choice. A guard keyed on the key's presence would attach
such a device writable, and a refusal would stop a qube from starting for a value nobody typed.
Refusing to start is also a behaviour change beyond the bug (C3.3). G chose the same `xen.xml`
approach; O prefers silent read-only over refusing.

N2. Option C misdescribed hot attach: accepted. Hot attach sets `read-only=yes` when the option is
missing and refuses only an explicit false value. FACTS.md says so, and says that at qube start an
explicit `read-only=no` on a mode r device now gives a read-only device without a message.

N3, G2, O2. Test path: accepted. `test_084` is gone. `test_615_libvirt_xml_block_devices`, which
renders required assignments through `create_config_file()`, is edited in place: the `backend1`
device gets `"mode": "r"` and its expected element `<readonly />`. No XML is copied, so main's
`<on_reboot>` change (7b50ef36) doesn't break it. The three other devices of that test keep
rendering without `<readonly />`: that is the writable control.
Rejected parts: a rejection test (there is no rejection), and committed tests for writable detach
with an unavailable or changed backend. Detach code and `block.xml` are unchanged, so such tests
would test main. The probe output stays in the lane as evidence.

N4. Verification, kind, issue, 4.3: accepted.
- Three arms: `test_615` passes with the change (158 passed in `qubesvm.py` and `devices_block.py`,
  `logs/1021-new-unit.log`) and fails with the base template (`5 != 6 : /domain/devices/disk
  children count`, `logs/1021-reverted-unit.log`).
- Live: stock, patched and restored package (v4.3.53 plus the `xen.xml` hunk) on Qubes OS 4.3.2,
  with the must-keep-working list R1 to R6 of `e2e/block.sh` (attach read-write and detach, `--ro`,
  detach after the backend turned read-only, required writable device and restart, required with
  `--ro`, auto-attach).
- Kind: the sec-kind sweep has queued `[sec:low]` with its grounds
  (SEC-KIND-SWEEP-20261214-QubesOS-qubes-core-admin-1021); this lane queues no second title change.
- No qubes-issues ticket exists, so no `Fixes` line.
- 4.3 is affected; the hunk applies to release4.3 d092db8b and to v4.3.53.

O1. Exact subject: accepted. `ext/block: attach required read-only devices read-only` (54).

## Non-blocking

N5, O3, O4, O5. Commit body: accepted, rewritten in the present tense with the frontend qube named.

N6. Hash wording and rebase: wording accepted (commit 5a27130c, tree bccf2534). Rebase rejected:
the branch applies cleanly on main 54618967 and on release4.3.

N7. `BlockDevice.mode` reads QubesDB without a None check: noted in the tracker note
(`PR-1021/TRACKER-NOTE.md`); not part of this change.

O6. Why only the mode moves; `read-only=true` is not normalised at start: accepted. FACTS.md has the
sentence; the normalisation gap (`test_615` already expects no `<readonly/>` for `True`) is in the
tracker note.

O7. Explicit `read-only=no`: accepted, see N2.

O8, O9. PR title and body: for the prose and judge step. FACTS.md lists what the live body breaks
(lane qube names, release tag, audit ID, KSM and Xen in the visible text, no `Models used:` line).

G3. Scope of the observed write: accepted. FACTS.md limits it to the loop device with
`blockdev --setro`; `losetup -r` refuses the write by itself.

G4. Default versus rejection on hot attach: accepted in FACTS.md and in the commit body.

G5. Unknown devices: accepted, no fallback added. `PR-1021/evidence/unknown_probe.out`: a required
assignment whose device is not available raises `UndefinedError` on main (`device_node`) and on the
revision (`mode`); `start()` refuses such a qube before the template is rendered.

G6. Subject "honor read-only mode for required devices"; split for a detach test: the subject keeps
O's wording (two critics asked for `ext/block:`; "honor" appears nowhere in the repository's log).
No detach test is added, so there is nothing to split.

O's choice of A (`block.xml`): superseded by N1 and G1, which O's review did not cover.
