# QubesOS/qubes-core-admin#1021: decision

Decision: **rewrite.** The change moves from `templates/libvirt/devices/block.xml` to the loop in
`templates/libvirt/xen.xml` that renders required devices, with a test of its own. One force-push.

Read on 14 Dec 2026 (13:52 and 20:02 UTC): head 5a27130c on base d6f47cb4, one commit, `2 files
changed, 11 insertions(+), 1 deletion(-)`. No review, no inline comment, no comment by a person
(one Codecov comment). No qubes-issues ticket exists for it. Main a9419362 (14 Dec) still attaches
such a device writable, and the branch merges cleanly there. release4.3 is affected too, and the
commit applies there.

## What was wrong with the code on the PR

The PR added `or device.mode == 'r'` to the condition in `block.xml` that emits `<readonly />`. I
first decided to keep it. The plan round of the council then showed that `block.xml` is rendered on
detach as well (`on_device_pre_detached_block()`), and I reproduced three effects with the module's
own fixtures (`evidence/detach_probe.out`): detaching a device that was attached writable reads the
backend's mode from QubesDB, renders `<readonly />` if the backend has switched to mode r since, and
raises `UndefinedError` when the backend's QubesDB handle is None. None of the three happens on
main. So the PR changed a path beyond the bug.

## What I wrote instead

- Owner of the state: the required-device loop of `xen.xml`. It is the only code between a required
  assignment and the libvirt config; dynamic attach has `pre_attachment_internal()`, which a
  required device never reaches. Three template lines set `read-only=yes` in a copy of the options
  when the device's mode is r. `block.xml` is untouched, so attach and detach render as on main.
- An assignment that says `read-only=no` gets a read-only device too. Dynamic attach refuses that
  combination; refusing to start the qube would be a behaviour change beyond the bug.
- `device.mode == "r"`: 2 places on base (both in `pre_attachment_internal()`), 3 on head. Reason:
  no Python code runs between a required assignment and the config, and the two existing places
  also set the `read-only` option that the `device-attach` event carries, so they can't move into
  the template without changing that event.
- Test: `test_617_libvirt_xml_required_block_read_only` after `test_616`, built like Marek's cdrom
  tests (6c7af109): a backend with a `TestQubesDB`, real required assignments,
  `create_config_file()`. Three devices: mode r, mode r with `read-only=no`, mode w. It also checks
  that the stored options are unchanged. The first draft edited `test_615` in place; the council
  blocked that, and it covered one of the three behaviours.

## Kind

The cross-family check of the sec-kind sweep kept `[bug:low]` on 14 Dec (17:57 UTC): the write
access comes from a required assignment that dom0's administrator made without `--ro`. This lane
queues no title or tag change.

## Size

`git diff --shortstat d6f47cb4`: before `2 files changed, 11 insertions(+), 1 deletion(-)`, after
`2 files changed, 56 insertions(+)`: 3 template lines (1 changed line before) and a 53-line test
(10 lines before). The growth is the test. It is under the 60-line mark where the ratio rule
starts, and it replaces a test that rendered `block.xml` alone.

## Proof

Run again on 14 Dec on a Qubes OS 4.3.2 lab: stock, a package with these three template lines,
stock again, with six normal-use cases. Folder `proof-for-publish/QubesOS__qubes-core-admin__1021`.

## Out of scope, kept as tracker notes

`TRACKER-NOTE.md`: `read-only=true` in a required assignment is not normalised; `BlockDevice.mode`
with a QubesDB handle that is None; the config of a required device that is not available;
`DeviceAssignment.clone()` shares the options dict.

## Council

Plan round, two patch rounds and the shape round: see RESPONSES.md of each round and SUMMARY.md of
the lane.
