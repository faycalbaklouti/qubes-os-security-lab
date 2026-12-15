A loop partition has no `loop/backing_file` either, so this rule exports every loop partition: after `losetup -P`, the partition of an image under `*/appvms/*/` shows up in `qvm-block` while its whole device stays hidden. With `ATTRS` above and a `DEVTYPE` check here, a partition follows its whole device, and the nine tests still pass:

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

Partitions of images in a `.qubes-exclude-block-devices` directory are still listed; that needs a qubes-linux-utils change I haven't tested.
