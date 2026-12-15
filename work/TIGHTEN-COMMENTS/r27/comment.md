The new rule marks every loop partition for export, because a partition, like an empty loop device, has no `loop/backing_file` attribute. I attached a partitioned image whose path matches `*/appvms/*/*.img*` with `losetup -P`. `qvm-block` then showed its partition while the whole device stayed hidden. Adding a `DEVTYPE` check limits the new rule to whole devices. With `ATTRS` instead of `ATTR`, the existing rule checks a partition against the backing file of its parent device. The nine dom0 list tests of QubesOS/qubes-core-admin#805 still pass with both changes (`test_003_list_loop_detached` with the added `udevadm settle`).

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

With the suggestion, `qvm-block` still lists a loop partition if its image is in a directory that contains `.qubes-exclude-block-devices`. That's because the helper `udev-block-add-change` reads `/sys/block/loopNp1/loop/backing_file`, which a partition doesn't have. Fixing this case would need a change to the helper in qubes-linux-utils. I haven't tested one.

Written with AI assistance (finding and suggested change by Claude Fable 5.2, tests by Claude Fable 5.2 and Gemini 4 Neon, text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2).
