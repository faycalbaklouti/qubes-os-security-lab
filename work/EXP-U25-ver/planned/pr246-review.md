Target: QubesOS/qubes-core-admin-linux#246 (open draft by crass, head 821b1e47, no reviews yet). One review, event COMMENT, bound to that head: a short body and one inline comment with a suggestion. No new PR.

---

Review body:

I tested this as an RPM (v4.3.26 plus this commit) on a fresh R4.3.2 install on Btrfs, and it fixes QubesOS/qubes-issues#7000. Without it the next qube that starts takes the freed loop number, and attaching the stale `dom0:loopN` gave another qube that qube's private volume. The nine dom0 list tests of QubesOS/qubes-core-admin#805 pass with it once `test_003_list_loop_detached` runs `udevadm settle` after `losetup -d`; as written, that test failed here with and without a fix.

Logs and builds: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7654c78dcdf4641ee0ab8de0b42c50889c921613/proofs/QubesOS__qubes-core-admin-linux__7000-stale-loop-export/README.md

Written with AI assistance.

---

Inline comment on `system-config/00-qubes-ignore-devices.rules`, right side, lines 21 to 29 of the PR head (from the existing `ATTR{loop/backing_file}` rule down to the new `KERNEL=="loop*"` rule):

A loop partition has no `loop/backing_file` attribute either, so this rule marks every loop partition for export. After `losetup -P`, the partition of an image under `*/appvms/*/` shows up in `qvm-block` while the whole device stays hidden. With `ATTRS` in the rule above a partition follows its whole device, and with a `DEVTYPE` check this rule only covers whole devices. The nine tests still pass with that:

```suggestion
ATTRS{loop/backing_file}!="*/appvms/*/*.img*|*/vm-templates/*/*.img*", ENV{QUBES_EXPORT_BLOCK_DEVICE}="1"

# An ATTR{loop/backing_file}!="..." will never match when the attr does not
# exist. However, empty loop devices need to have ENV{QUBES_EXPORT_BLOCK_DEVICE}="1",
# so that they will be unexported.
ENV{.LOOP_SETUP}="$attr{loop/backing_file}"
# Only match on loop devices, just in case non-loop devices come through
# here in the future.
KERNEL=="loop*", ENV{DEVTYPE}=="disk", ENV{.LOOP_SETUP}=="", ENV{QUBES_EXPORT_BLOCK_DEVICE}="1"
```

A partition of an image in a `.qubes-exclude-block-devices` directory is still listed with this, because `udev-block-add-change` reads `/sys/block/loopNp1/loop/backing_file`, which a partition doesn't have. That would be a change in qubes-linux-utils, and I haven't tested one.

---

Facts behind each sentence (for the judge; not part of the post). File names are logs in the proof folder.

- "it fixes #7000": `u25vb-vb05-pr246.txt`, RESULT line of ARM 4 (0 of 4 stale entries, attach refused), and test_003 in `u25vb-vb09.txt` part 1.
- "Without it ... gave another qube that qube's private volume": official signed 4.3.26-1, same steps, `u25vb-vb02v2.txt`, RESULT lines of ARM 1 and ARM 3 (the other qube read `VER-VICTIM-PRIVATE-MARKER`).
- "The nine dom0 list tests ... pass": `u25vb-vb08.txt` part B, block "draft #246 (1.3.pr246)", eight tests; test_003 with and without `udevadm settle` for four builds in `u25vb-vb09.txt` part 1. The tests ran one at a time with qubesd stopped, not under the project's test runner.
- Partition cases with #246: `u25vb-vb05-pr246.txt`, D2 to D4. With the suggested lines: `u25vb-vb10.txt` (D4 not listed, D3 still listed, nine tests pass, the steps of #7000 still fixed).
- The suggestion as a diff on top of #246: `qubes-core-admin-linux-pr246-suggestion-on-top.diff`. Lines 21 to 29 are those of the rules file at the PR head (hunk `@@ -20,6 +20,14 @@`); check them against the live diff before posting.
- #246 does not mention #7000, and #7000's timeline shows no link to it (`18-issue-7000-timeline.txt` in the lane's `logs/`). The review body creates that link.
