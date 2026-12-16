Title: Block device attached to dom0 and then released can be attached to a domU

### Qubes OS release

4.3.2



### Brief summary

Block devices which have been attached to dom0 and are released afterwards can be attached to a domU. This can be a security problem.



### Steps to reproduce

1. In dom0 run `swapoff -all`. This releases dom0's swap device.
2. Attach the released block device to a domU
3. The domU can inspect/modify the contents of memory previously used by dom0
4. (untested) Perhaps the dirty swap can even be attached back to dom0.


### Expected behavior

Devices previously attached to dom0 should either not be available for attaching to domUs, or there should be a very big warning.



### Actual behavior

No restriction for attaching devices cross-VM.



### Additional information

Considering similar attaching is possible from domU to domU too, it may be worth to have a policy for the possibility/warnings controlling the rules for attaching devices. E.g., a device previously attached to a less trusted (e.g. networked) qube should not be possible to attach to a more trusted (e.g. offline vault) qube.

