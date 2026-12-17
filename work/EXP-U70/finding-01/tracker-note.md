# Dom0 maps a guest's ioreq page over its own RAM page with the qubes-dev kernel

When the VirtIO-GPU frontend sets up a device on a PV dom0 running the R4.4 development kernel, dom0 maps the ioreq page of the guest over one of its own RAM pages. Dom0 then writes into a page the guest owns and hands out pages it never cleared. Every destroyed guest also stays behind as a dying domain. No released Qubes kernel contains this code.

The change that does it maps the machine frame of the ioreq page at the direct-map address of the dom0 page that has the same number. Nothing removes the mapping later. A prototype change that maps the frame at an unpopulated page instead removed every effect in the test. Reverting it brought them back.

The test ran on Xen 4.19.6-9 inside a KVM virtual machine, with the development kernel in dom0 and in the guest. The record, the harness, the logs and the prototype change are in the proof folder `proofs/QubesOS__linux-next__privcmd-pv-ioreq-alias`.

Written with AI assistance: the AI found the bug, wrote the harness and the prototype change, ran the tests and wrote this note.
