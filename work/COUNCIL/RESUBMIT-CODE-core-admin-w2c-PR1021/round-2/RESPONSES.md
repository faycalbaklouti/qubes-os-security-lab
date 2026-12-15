# Responses, round 2 (patch), QubesOS/qubes-core-admin#1021

Author: anthropic/claude-fable-5-2. Critics with a valid answer: openai/gpt-6.3-astra (G),
ai-gateway/gemini/gemini-4-neon (N), anthropic/claude-opus-5-5 (O). Three blocking points, all from
N: the test (N1, N2) and the commit body (N3).

After the round: the three template lines in `templates/libvirt/xen.xml` are unchanged. The test is
new: `test_615_libvirt_xml_block_devices` is as on main again, and
`test_617_libvirt_xml_required_block_read_only` is added after `test_616`. The commit message is
rewritten. New commit 9e48ca16, tree 3fda70f6 (round-2 tree eaa15f82, PR head tree bccf2534).

`git diff --shortstat d6f47cb4`: PR head 11 insertions and 1 deletion, round-2 tree 5 insertions,
now 56 insertions (3 in the template, 53 in the test). The growth is the test and has one reason
(N1, N2, G1, O1): the two-line edit of `test_615` changed an existing test and covered one of the
three behaviours; the new test covers all of them with the module's QubesDB fixture and real
assignments, the way Marek's two cdrom tests (6c7af109) render required block devices.

## Blocking

N1. Behaviour the message names had no test: fixed in the test. `test_617` assigns three required
devices of a backend with a `TestQubesDB`: mode r with no option, mode r with `read-only=no`, mode
w with no option. It asserts `<readonly/>` for the first two and not for the third, and that the
stored options of all three are unchanged after `create_config_file()`. Arms
(`logs/1021-final-arms.txt`): with the base template the first two devices are writable; with the
override only when `read-only` is unset, the second is; with `options.update()` in place of the
copy, the stored options change; with `read-only=yes` for every device, the third is read-only.
The test fails in each of the four and passes on the branch (whole module: 103 passed, 7 skipped).

N2. An existing test was repurposed and `mode` was a Mock attribute: fixed. `test_615` is not
touched. The new test reads the mode through `BlockDevice.mode` from QubesDB, so it also fails if
the template and that property ever disagree on the value's type.

N3. The body contradicted itself on what dynamic attach does and overstated sentence 1: fixed.
Sentence 1 now has the condition: "and the assignment doesn't say read-only=yes". The second
paragraph says: "Dynamic attach goes through pre_attachment_internal(). It makes such a device
read-only by default and refuses read-only=no." "Dynamic attach" is Marek's term in 6c7af109 for
everything that isn't the before-boot attach in `xen.xml`, and it includes auto-attach at qube
start.

## Non-blocking

G1, O1. Explicit `read-only=no` and the stored options in the test: fixed, see N1.

G2. A control with a real mode value: fixed, the third device has mode w in QubesDB.

G3, O5. "When that state is only the block layer flag ..." generalised and had a loose "that":
fixed. 'On a loop device made read-only with "blockdev --setro", writes from the frontend qube then
reach the device.'

G4, O4, N6. "Force read-only=yes there too, also for an assignment that says read-only=no, which
hot attach refuses": fixed. "Set read-only=yes there, also over an explicit read-only=no."

G5, N4, O6. Checker warnings on the message, one sentence each. `prefix`: `ext/block:` is in the
repository guide (section 5), and Marek's 6c7af109 uses it for a change in the block templates.
S11: the "--" is the option in `blockdev --setro`, a literal command. The subject keeps the
wording round 1 settled.

N5, O2. Why the fix is in `xen.xml`: fixed. "block.xml stays as it is, because detach renders it
too." Why it sets read-only instead of refusing to start, and that it works on a copy, stay out of
the message: the first is for the PR text (FACTS.md), the second is in the diff and has a test.

O3. "Hot attach": fixed, "Dynamic attach".

O7. Two things that stay out of the PR: both are in `PR-1021/TRACKER-NOTE.md` now (`read-only=true`
is not normalised at start; `DeviceAssignment.clone()` shares a non-empty options dict, so dynamic
attach writes into stored options).

Shape check on the new commit: 0 failures, 1 warning (`test-copy`,
`qubes/tests/vm/qubesvm.py:2599-2604`, "written 7 times"). The sentence: those lines are the start
every libvirt XML test of the module has (`get_vm`, `netvm`, `virt_mode`); six of the seven copies
are upstream's.

Lint: black 26.12.0 passes; pylint 4.2.0 exits 2 with five `import-error` lines for `sphinx` in
`qubes/dochelpers.py`, on the base and on the branch; mypy 1.16.0, run without
`--install-types --non-interactive` (no network in the container), reports no issues in 63 source
files (`logs/ci2-new-1021.log`).

Live run: the package of the 18:20 UTC lab run is v4.3.53 plus these three template lines (the
installed `xen.xml` has the sha256 of that build, aecbb127...), so the run covers what ships; the
test file isn't part of what qubesd loads.
