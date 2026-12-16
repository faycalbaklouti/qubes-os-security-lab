At startup, a qube can write to a block device its backend qube offers read-only if assigned with `qvm-block assign --required` without `read-only=yes`. The write reaches the read-only loop device's backing file. 

Dynamic attach applies the device's mode in `pre_attachment_internal()`. Required devices bypass that function: at startup, `xen.xml` renders the libvirt config using only the assignment options.

For required block devices in mode r, `xen.xml` now adds `read-only=yes` to a copy of the assignment options. The check belongs here because qubesd also renders `devices/block.xml` on detach.

 At qube start, such a device is attached read-only even if the assignment says `read-only=no`. Dynamic attach rejects that combination, but refusing to start the qube would be a broader change.

release4.3 has the same bug.

[collapsed: Testing and verification]

[collapsed: Required assignment of a read-only device, stock vs. with the change]

Written with AI assistance: AI models found the bug, wrote the fix, the test and this text, and ran the tests on Qubes OS 4.3.2 and in a container, with no check by hand.
