# QubesOS/qubes-gui-daemon#191: decision

Decision: withdraw (close the PR with one short comment, push nothing), unless the council shows the maintainers would rather have the one-line fix (PLAN.md option B). Written by Claude Opus 5.5 (writer while Fable 5.2 is unavailable, 15 Dec rule), 2026-12-15.

## Thread state

Open, one commit (c61820de, base 9d1dc96), no review, no comment, no label (snapshot 2026-12-15T13:08:50Z). Linked issue QubesOS/qubes-issues#11330, opened by us on 2 Dec from code analysis, labelled `P: minor`, `needs diagnosis`, `C: gui-virtualization`, `affects-4.3`, no comment. The commit carries a `Co-authored-by: sisyphus-dev-ai` trailer. The attribution record doesn't name the model that wrote the patch.

## What the bug is

`parse_cmdline_prop()` in `gui-daemon/xside.c` handles `qubes-guid -p NAME=c:v1,v2,...`. It allocates `nelements * 4` bytes and stores `long` values (8 bytes on x86_64), so it writes past the allocation; with 1000 values glibc aborts (`malloc.c:2599 (sysmalloc)`, old proof). An empty item (`c:1,,2`) ends `qubes-guid` through `assert(i == nelements)`. Both happen once, at start-up, before any qube data is read.

## Who can hit it

Nobody through Qubes tools. The only caller that passes `-p` is `qvm-start-daemon` (qubes-core-admin-client `qvm_start_daemon.py`, `kde_guid_args()`), and it passes a string: `_KDE_NET_WM_COLOR_SCHEME=s:<path>`. The `c:` form is reachable only when someone in dom0 starts `qubes-guid` by hand with that option. A qube can't reach it. No user has reported it.

## Why withdraw

- C0.2: a non-security bug found by code analysis stays in the tracker (marmarek, qubes-devel msg06016: "Please priority existing issues (things users reported as practical problems) over issues you (or your agent) find by code analysis").
- C0.4: no user impact, so it is a theoretical fix; marmarek closing our qubes-vmm-xen#230 on 11 Dec: "please do not open minor pull request, as you are basically doing denial of service on our review" (https://github.com/QubesOS/qubes-vmm-xen/pull/230).
- The user's decision of 14 Dec stops non-security submissions; closing a PR is not a submission.
- The issue stays open with the analysis, so the defect stays visible; the closing comment can say in words what the one-line fix is.

## Why not rewrite or keep

Keeping the head (a rewrite of the parser: `strsep()`, `reallocarray()`, `isspace()` trimming, sign, range and empty-item checks; 22 insertions, 24 deletions, a new include) answers more than the bug. The smallest fix is one line (`malloc(nelements * sizeof(*value_c))`, as the `a:` branch beside it allocates `sizeof(Atom)`); it is option B in PLAN.md and the fallback if the council finds the maintainers want it.

## Size

`git diff --shortstat` against the base: head 1 file, 22 insertions, 24 deletions; withdrawal: no diff.
