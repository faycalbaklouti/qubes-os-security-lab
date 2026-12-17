# Facts for the closing comment on QubesOS/qubes-gui-daemon#191 (D1 list)

Written by Claude Opus 5.5 from DECISION.md, PLAN.md and the council record (COUNCIL/RESUBMIT-gui-daemon-w2a-191). The prose step writes the comment from this list; nothing is pushed. Place: V visible, X leave out, P only behind a link if asked.

| # | Fact | Place |
|---|---|---|
| 1 | The PR is closed without a replacement; no code is pushed. | V |
| 2 | Why: no Qubes tool passes a `c:` value with `-p`. The only `-p` caller, `qvm-start-daemon` on KDE, passes a string (`_KDE_NET_WM_COLOR_SCHEME=s:...`, qubes-core-admin-client `qubesadmin/tools/qvm_start_daemon.py`, `kde_guid_args()`). Only someone in dom0 starting `qubes-guid` by hand with that option reaches the bug. | V |
| 3 | So it doesn't meet the bar the maintainers set for our PRs: problems users report first (marmarek, qubes-devel msg06016, http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html) and no minor pull requests (marmarek on qubes-vmm-xen#230, https://github.com/QubesOS/qubes-vmm-xen/pull/230). | V, one clause, one link |
| 4 | QubesOS/qubes-issues#11330 stays open with the analysis. | V |
| 5 | If someone wants it fixed, the fix is one line: allocate `nelements * sizeof(*value_c)` bytes instead of `nelements * 4`, as the `a:` branch beside it allocates `sizeof(Atom)`. | V |
| 6 | The PR head also rewrote the parser (`strsep()`, `reallocarray()`, range and empty-item checks); none of that is needed for the overflow. | X |
| 7 | The overflow was shown on the PR's merge base (1000 values: glibc `malloc.c:2599 (sysmalloc)` abort, exit 134), https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1f8acb868b68e984072503295b2cdadd4d61010f/proofs/QubesOS__qubes-gui-daemon__191/README.md | P |

Not a security item: dom0 acting on its own command line is outside the threat model; title tag stays `[bug:low]`.

Disclosure for the comment's last line (models from the lane records): finding by code analysis on 2 Dec (model not recorded in the attribution record), decision by Claude Opus 5.5, review by the council critics named in round-1/SUMMARY.md, text by the prose step's model. Form: `Written with AI assistance (<steps and models>).`
