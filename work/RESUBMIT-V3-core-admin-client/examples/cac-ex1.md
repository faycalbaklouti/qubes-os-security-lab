Assignments use virtual_device, which does not have data -> sbdf
attribute. Put empty string in that place, instead of None, to avoid
TypeError while sorting entries.

Fixes QubesOS/qubes-issues#10980
