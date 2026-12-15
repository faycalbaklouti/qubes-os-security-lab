# Facts for the closing comment on QubesOS/qubes-gui-daemon#196 (D1 list)

Written by Claude Opus 5.5 from DECISION.md, PLAN.md and the council record (COUNCIL/RESUBMIT-gui-daemon-w2a-196). The prose step writes the comment from this list; nothing is pushed. Place: V visible, X leave out, P only behind a link if asked.

| # | Fact | Place |
|---|---|---|
| 1 | The PR is closed without a replacement; no code is pushed. | V |
| 2 | Why: no window manager is known to leave `_NET_CURRENT_DESKTOP` past the end of `_NET_WORKAREA`. The state was produced only by setting the two root properties by hand with `xprop`. xfwm4 4.18 kept them consistent while changing the number of workspaces (5 of 5 tries); i3 deletes `_NET_WORKAREA` and awesome doesn't set it, so `qubes-guid` takes its "no _NET_WORKAREA" path there. KDE was not tried. | V (the first sentence and the xfwm4 result; the rest only if asked) |
| 3 | So it doesn't meet the bar the maintainers set for our PRs: problems users report first (marmarek, qubes-devel msg06016) and no minor pull requests (marmarek on qubes-vmm-xen#230, https://github.com/QubesOS/qubes-vmm-xen/pull/230). | V, one clause, one link |
| 4 | QubesOS/qubes-issues#11356 stays open with its reproducer and cause; if a window manager is found that does this, the approach of this PR (read the property from offset 0 and take the current desktop's entry, so a short property reaches the existing "window manager bug?" path) is in the closed PR. | V |
| 5 | Tests of the PR head (bare-metal dom0 with `xprop`, Xvfb with ASan and UBSan, xfwm4 workspace switching), https://github.com/faycalbaklouti/qubes-os-security-lab/blob/552ea19c5c46f11d3d93a663d192683c59f93e0b/proofs/QubesOS__qubes-gui-daemon__196/README.md | P |
| 6 | Alternatives considered (a non-fatal `BadValue` in the X error handler) | X |

Not a security item: only a dom0 X client can set the root properties; title tag stays `[bug:low]`.

Disclosure for the comment's last line (models from the lane records): finding by code analysis on 10 Dec (Claude Opus 5.5 per the attribution record for the patch; the finding's model as recorded there), decision by Claude Opus 5.5, review by the council critics named in round-1/SUMMARY.md, text by the prose step's model. Form: `Written with AI assistance (<steps and models>).`
