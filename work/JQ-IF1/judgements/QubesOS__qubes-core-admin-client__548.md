# QubesOS/qubes-core-admin-client#548 (IF1-9890-pr): clarity judgement before posting

A maintainer first needs to know that `ls -s QUBE` prints other qubes' assignments, in all three tools. The first two lines say that and repeat marmarek's "they are all qvm-device".

The proof is visible: the four-row table, and the sentence saying the 13-command diff is exactly those three lines (the diff itself is in the "After" fold).

One thing was confusing: the row `qvm-pci ls -s sys-net` -> nothing, with no word on the lab's sys-net having no PCI device. I added one sentence for it. I also added a one-line offer of a release4.3 PR next to the existing note that the test hunk needs new context there.

Kept: the verbatim blk.img path in the folded setup trace, which matches the linked logs and holds no secret or host name. There are three folds: before, after with the diff, unit tests and lint. The title follows the commit subject, with [bug:low].
