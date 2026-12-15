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