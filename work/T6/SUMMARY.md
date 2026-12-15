# Lane T6: sweep section 3 bookkeeping

Tracker commit: 0e96192 (new docs/not-sent-accounting-2026-12-12.md; 3 "Pending." manifest rows replaced, 3 rows added; one "Corrected 12 Dec" pointer in advisories 03, 09, 10, 11, 12, 15, 16, 22, 23, 25, 31, 36, 46). No upstream posts, no Matrix posts, no renames, no history rewrite.

Inventory delta for VS/inventory.csv (not edited, owned by lane VS):
- ledger qubes-anaconda-addon -> not sent yet; candidate after nested installer run
- ledger qubes-gui-agent-xen-hvm-stubdom -> not sent (contained); full-tcb 17 candidate
- ledger qubes-vmm-xen-stubdom-linux -> not sent (trusted inputs/contained); Patch0005 candidate

Counts: 3-A 14 rows (4 in test: 11331e GX-privcmd, p2/0009+0010 GX-blk, p2/0013 GX-misc; 9 not sent; 1 covered upstream). 3-B 5 rows (4 not sent under QEMU AI policy, 01c covered on Qubes main; p3/0004 moved to 3-C). 3-C 6 rows (all not sent; 2 candidates; legacy 32/33 skipped as EOL). 3-D 3 (h10-02 no impact, 11327b covered by libxenvchan RFC, m2-04 no impact). 3-E 1 (candidate). 3-F 30 rows (6 sent with issue+PR or PR, 1 sent as issue only, 2 partly covered, 21 not sent).
