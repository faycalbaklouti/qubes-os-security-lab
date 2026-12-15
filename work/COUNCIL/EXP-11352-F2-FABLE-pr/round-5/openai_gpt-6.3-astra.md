BLOCKING: none

NON-BLOCKING:
- T7, fold 1: “F2-2 and F2-3 tighten the rules behind another net qube, F2-3 while qubes-firewall resolves another qube's hostname rule.” In `10-f2.sh`, F2-3 verifies the stricter rules before starting the other lookup. The return overlaps the lookup, not the tightening. | “F2-2 and F2-3 tighten the rules behind another net qube. In F2-3 the client returns while qubes-firewall resolves another qube's hostname rule.”
- T7, fold 1: “For each of the three arms, `52-all-fix.sh` runs `./10-f2.sh <arm>` and the other steps of the folds below” implies identical coverage. Folds 4 and 5 explicitly exclude some checks from the final stock run. | “For each of the three arms, `52-all-fix.sh` runs `./10-f2.sh <arm>`. Folds 4 and 5 list the additional checks and which arms ran them.”
- W7, fold 1: “the first and the last packet counted in the table” excludes F2-2 and F2-3, which also have these timestamps but no visible table rows. | “`blocked_from` and `blocked_to` give the times of the first and last packets to the two blocked IPv4 addresses, relative to the start of the case.”
- S6, disclosure: the mechanical checker returned zero failures and one warning for the required `Models used:` sentence. | Keep the complete attribution. The disclosure requirement takes precedence over splitting this sentence ([maintainer guidance](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/338)).

CHOICE: Keep the revised opening, security grounds, control result, explicit unresolved case, parse-error explanation, single merge-check link and non-closing issue reference. The first connection is supported by F2-5. The control distinguishes filtering from lost connectivity, and the unresolved case limits the security claim. Keep the detailed evidence folded rather than expanding the visible explanation ([#905](https://github.com/QubesOS/qubes-core-admin/pull/905), [#915](https://github.com/QubesOS/qubes-core-admin/pull/915), [#859](https://github.com/QubesOS/qubes-core-admin/pull/859)).

VERDICT: ready after the non-blocking changes
