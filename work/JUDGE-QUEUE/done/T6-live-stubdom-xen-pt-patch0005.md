# T6-live-stubdom-xen-pt-patch0005 (judged by JQ9-T6live)

Posted: https://github.com/QubesOS/qubes-issues/issues/11403 (GraphQL createIssue, "Minor bug report (Markdown template)", issueTypeId Bug; labels P: minor, type Bug confirmed in the response and on the rendered page).
Title: `stubdom xen_pt: 4-byte config writes skip the save-back in Patch0005 (1 << 32) [bug:low]`

Checks before posting (12 Dec):
- No duplicate: searches in QubesOS/qubes-issues and QubesOS/qubes-vmm-xen-stubdom-linux only find #9003 (closed) and stubdom-linux#65 (closed, the sibling 1L shift fix).
- `main` of qubes-vmm-xen-stubdom-linux at 33cfacfd (version 4.4.0) still carries `emul_mask |= ( (1 << (reg->size * 8) ) - 1 ) ...` in patch 0005.
- Issue only, no PR (marmarek on qubes-vmm-xen#230 asked for no minor PRs; the fix diff is in the issue).

Changes to the lane draft (clarity judgement):
- Release heading starts with "Qubes OS 4.3.2", names bare metal with VT-d and Xen version; `main` untested stated plainly; dropped the unverified "QEMU 11.1.3" detail.
- First summary sentence says what breaks for whom (HVM qube with an assigned PCI device).
- Actual behavior: replaced the derived old/new table with the three decisive verbatim trace lines (stock step 1 + toggle, fixed step 1), visible; kept the COMMAND / cache line / interrupt line table.
- Kept both folds (stock = before run, fixed = after run with lsusb regression); proof permalink 8c6daa1d unchanged.
- Six official headings kept; `Written with AI assistance.` last.
