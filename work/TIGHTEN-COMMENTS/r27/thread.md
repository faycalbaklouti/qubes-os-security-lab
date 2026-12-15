# Thread https://github.com/QubesOS/qubes-core-admin-linux/pull/246 as read on 2026-12-14T15:51Z (GitHub API)

Pull request "Ensure that loop devices with no backing file have QUBES_EXPORT_BLOCK_DEVICE set" by crass, open (draft), created 2026-11-18T06:28:54Z, last update 2026-12-14T03:57:09Z. Labels: none.

## Opening text by crass

This allows the empty loop device to get run with `udev-block-add-change`, which will cause the device to be removed from qubesdb and thus be unexported. The empty loop device is not picked up by the existing rule because `ATTR{loop/backing_file}!="..."` will never match when the attr does not exist. To work around this create a hidden variable to store the value of `ATTR{loop/backing_file}` under substitution, which yields the empty when the attr does not exist. Then check if the variable is empty to determine that the loop device is empty and have the `QUBES_EXPORT_BLOCK_DEVICE` set.


## comment 6971148171 by codecov-commenter, 2026-11-18T06:37:23Z

(bot comment, omitted)

## review (COMMENTED) 6324499544 by faycalbaklouti (ours), 2026-12-14T03:57:08Z

I tested this as an RPM (v4.3.26 plus this commit) on a fresh R4.3.2 Btrfs install in a nested VM, and it fixes QubesOS/qubes-issues#7000. Without it the next qube that starts takes the freed loop number, and attaching the stale `dom0:loopN` gave another qube that qube's private volume. The nine dom0 list tests of QubesOS/qubes-core-admin#805 pass with it once `test_003_list_loop_detached` runs `udevadm settle` after `losetup -d`; as written, that test failed here with and without a fix. I ran each test alone in dom0, not under the project's test runner.

Logs and builds: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7654c78dcdf4641ee0ab8de0b42c50889c921613/proofs/QubesOS__qubes-core-admin-linux__7000-stale-loop-export/README.md

Written with AI assistance.

## inline review comment on system-config/00-qubes-ignore-devices.rules lines 21-29 4908161024 by faycalbaklouti (ours), 2026-12-14T03:57:09Z

Diff hunk it is attached to:

```diff
@@ -20,6 +20,14 @@ GOTO="qubes-ignore-devices-end"
 LABEL="qubes-devices-check-export"
 ATTR{loop/backing_file}!="*/appvms/*/*.img*|*/vm-templates/*/*.img*", ENV{QUBES_EXPORT_BLOCK_DEVICE}="1"
 
+# An ATTR{loop/backing_file}!="..." will never match when the attr does not
+# exist. However, empty loop devices need to have ENV{QUBES_EXPORT_BLOCK_DEVICE}="1",
+# so that they will be unexported.
+ENV{.LOOP_SETUP}="$attr{loop/backing_file}"
+# Only match on loop devices, just in case non-loop devices come through
+# here in the future.
+KERNEL=="loop*", ENV{.LOOP_SETUP}=="", ENV{QUBES_EXPORT_BLOCK_DEVICE}="1"
```

A loop partition has no `loop/backing_file` attribute either, so this rule marks every loop partition for export. After `losetup -P`, the partition of an image under `*/appvms/*/` shows up in `qvm-block` while the whole device stays hidden. With `ATTRS` in the rule above a partition follows its whole device, and with a `DEVTYPE` check this rule only covers whole devices. The nine tests still pass with that (test_003 with the added `udevadm settle`):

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
