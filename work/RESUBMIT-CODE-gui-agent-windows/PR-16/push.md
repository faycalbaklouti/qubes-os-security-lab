# push.md: QubesOS/qubes-gui-agent-windows#16 (pr-keep)

Nothing to push: the code stays exactly as it is on the PR.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-gui-agent-windows/pull/16 |
| head branch | `fix/keycode-bounds` (our fork) |
| base | `master`, `e32cf3a072f760793d6d1440830a6216ca95faf8` |
| head commit | `dc8ae589b996051196587172613a72ddc943ce24` (author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailer, signed on 10 Dec) |
| tree | `28c40f8126bcf6c951ca34147380ec7ff86e199d`, the tree of the shape round (COUNCIL/RESUBMIT-CODE-gui-agent-windows-16/round-2) |
| bundle | `qubes-gui-agent-windows-16-keep.bundle`: this one commit on `refs/heads/fix/keycode-bounds`, prerequisite `e32cf3a0` (`logs/bundle-verify.txt`) |

Don't amend, rebase, re-sign or force-push `dc8ae589`. The maintainer approved this exact commit. Its red CI job (pipeline 3181574802) is a Windows builder timeout before this component was built, already explained on the PR on 14 Dec. A pipeline retry is the maintainers' button, not a reason to push.

Before the body edit, check that nothing moved:

```
git ls-remote https://github.com/QubesOS/qubes-gui-agent-windows refs/pull/16/head   # still dc8ae589b996051196587172613a72ddc943ce24
git ls-remote https://github.com/QubesOS/qubes-gui-agent-windows refs/heads/master   # e32cf3a072f760793d6d1440830a6216ca95faf8, or #16 still merges cleanly
```

Also check that there is no comment or review by another person after 2026-12-10T16:19:48Z (omeg's approval; after it only our CI comment of 14 Dec 04:42).

The judge's step: publish proof-for-publish/QubesOS__qubes-gui-agent-windows__16 first, so PROOF_URL in the facts has a permalink. Then have the prose step write the body again from FACTS.md (regenerate, don't append; the current body's Wine table tested the first version of the patch and must not be reused), and run D6 and `style-check --kind pr-body --repo QubesOS/qubes-gui-agent-windows --title "vchan-handlers: ignore keycodes outside the keymap tables [bug:low]"` on it. Keep the title, keep "the patched agent was not run in a live Windows qube" visible, and edit the body in place once. Under the 14 Dec stop on non-security submissions, whether that body edit goes out now is the judge's call. No reply is owed: nobody asked for a change.
