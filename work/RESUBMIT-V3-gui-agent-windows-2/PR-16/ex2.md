# PR #7 by marmarek (merged): Connect vchan to GUI domain instead of dom0

Window buffers are already shared with correct domain id, but control
connection had still hardcoded dom0

Fixes QubesOS/qubes-issues#10043
