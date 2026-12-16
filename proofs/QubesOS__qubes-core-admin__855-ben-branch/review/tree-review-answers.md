# PERF-855-BEN-benpr round 1 (shape), answers by Claude Opus 5.5

Critic: openai/gpt-6.3-astra, verdict ship, 0 blocking points. Tree reviewed: 046b8a6630c1444e03b003fa4271c8e2be0a7a54.
`git diff --shortstat e9da89d7 HEAD` before and after this round: 5 files changed, 205 insertions(+), 152 deletions(-)
both times; the round changed one commit message and no code.

1. Smallest fix (one attachment map per block listing, the node XML memo reused; the removals restore the base):
   agreed, no change.
2. Owner of the attachment map is `get_device_attachments()`; listings and single lookups request it, the two
   event-cache callers consume the listing; the attached-devices scan and `find_unused_frontend` are different jobs:
   agreed, no change.
3. Owner of the node XML memo is `PCIDevice.hostdev_details_xmldesc()`; the listing loop's own XML read for the name
   is the base's and not repeated by the memo: agreed, no change (main later replaced that read with
   `listDevices("pci")`, outside this PR).
4. Helpers and fixtures searched, nothing new needed: agreed, no change.
5. The four per-test `offline_mode` settings become redundant with the fixture default: kept as the critic advises,
   pre-existing lines stay out of this change.
6. A listing's shared map picks the last matching frontend if two qubes had the same backend port attached:
   rejected for a change. `get_device_attachments()` already had these semantics on the base for the event cache
   (`on_qdb_change`, `on_domain_init_load`), and qubesd refuses a second attachment of a device
   (`DeviceAlreadyAttached`, seen in the integration run on the base's code path), so no supported case needs
   another branch.
7. Restored unused-target checks and the removed PVH exclusion match the base: agreed, no change.
8. Commit 1 said the repeated block XML reads are "handled in the next commit", but the next commit is the PCI one:
   fixed in the owner (the message): the sentence now ends "The repeated XML reads are in BlockDevice.attachment."
   The message change gives new commit ids (head 3ce3f478); the tree stays 046b8a6630c1444e03b003fa4271c8e2be0a7a54.
