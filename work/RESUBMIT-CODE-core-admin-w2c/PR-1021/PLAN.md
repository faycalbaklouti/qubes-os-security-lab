# Plan: QubesOS/qubes-core-admin#1021 (required read-only block device attached writable)

## Problem

A block device that its backend reports read-only (QubesDB `mode=r`) is attached writable when it
comes from a `qvm-block assign --required` assignment. `qvm-block attach` and auto-attach go through
`pre_attachment_internal()` (`qubes/ext/block.py:547-551`), which sets `read-only=yes` for such a
device and refuses `read-only=no`. A required device is rendered straight into the libvirt config at
qube start (`templates/libvirt/xen.xml:165-170`, with `assignment.options`), and `block.xml` only
looks at the `read-only` option. When the backend's read-only state is only the block-layer flag
(`blockdev --setro`), the qube's writes reach the device (shown on bare-metal Qubes OS 4.3.2).

The open PR is one commit: 1 non-test line (`or device.mode == 'r'` in `block.xml`) and a 10-line
test. No review yet.

## Options

A. Keep the code. Replace the commit only for its subject (62 characters, limit 60). Same tree as
   the current head (bccf2534).
B. Normalise in Python at qube start: a `domain-pre-start` handler in `qubes/ext/block.py` that sets
   `read-only=yes` in the options of required assignments whose device has mode `r`.
C. Refuse to start the qube when a required device is read-only and its assignment does not say
   `read-only=yes`, as hot attach refuses `read-only=no`.

## Trade-offs

- `block.xml` is the only code that turns a required assignment into XML, and the only code both
  paths share. A is one condition there. It makes the template the third place that tests
  `device.mode == "r"` (the other two are in `pre_attachment_internal()`); those two also feed the
  `read-only` value of the `device-attach` event, so they can't move into the template without a
  behaviour change.
- B needs about 10 lines and changes the stored assignment (the options are saved in `qubes.xml`),
  so a device that is later writable again stays read-only.
- C turns a silently wrong attach into a qube that does not start. It is a behaviour change beyond
  the bug.
- Strict Jinja (`qubes/app.py:1415`): `device.device_node` on line 3 of `block.xml` is evaluated
  before the new `device.mode`, and only `BlockDevice` has it, so A adds no new failure for an
  unknown device.

## Maintainers' preference (evidence)

- The smallest idiomatic change: the median commit changes 5 non-test lines (repository guide,
  section 5); "ext/block: prefer connecting cdrom as xvdd" (6c7af109, Marek) made its decision in
  the same template.
- The test uses the module's own `TestVM`, `get_qdb` and `Port`, numbered 084 after 083.

## Choice

A: keep the tree, new commit subject with the `ext/block:` prefix the repository uses for this code.

## Outcome of round 1 and choice (14 Dec, 15:50 UTC)

Three valid critiques (GPT 6.3, Gemini 4 Neon, Opus 5.5), seven blocking points, all answered in
round-1/RESPONSES.md.

The round found that option A, the current head, changes the detach path: `block.xml` is also
rendered by `on_device_pre_detached_block()`, and with `or device.mode == 'r'` a writable detach
reads the backend's mode, can render `<readonly />`, and fails when the backend's QubesDB is
unavailable (reproduced, evidence/detach_probe.out).

Choice: option D, which the plan didn't have. The required-device loop of
`templates/libvirt/xen.xml` sets `read-only=yes` in a copy of the options when the device's mode
is r; `block.xml` is not changed. The test is an in-place edit of
`test_615_libvirt_xml_block_devices`. A guard keyed on an explicit `read-only` option and a
refusal at start are rejected: hot attach writes `read-only` into the stored options of an
assignment that has other options (evidence/alias_probe.out), so a stored "no" is not always the
administrator's.
## Outcome of round 2 (14 Dec, 19:45 UTC)

Three valid critiques (GPT 6.3, Gemini 4 Neon, Opus 5.5), three blocking points (the test twice,
the commit body), all answered in round-2/RESPONSES.md. The three template lines stay. `test_615`
is as on main again; the new `test_617_libvirt_xml_required_block_read_only` renders three required
devices (mode r, mode r with `read-only=no`, mode w) through the module's QubesDB fixture and checks
the stored options. The commit message is rewritten. Tree 3fda70f6; 56 insertions (3 template, 53
test).
