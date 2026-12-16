# QubesOS/qubes-core-agent-linux#715: decision (RESUBMIT-V3, 16 Dec 2026)

**Keep the code.** The tree stays `ed0ed97a857e6f21a25967663a565b6c7331fb69`, the tree of the posted head `eb8df404`. The
commit is `032b7322` from the earlier rework (lane RESUBMIT-CODE-core-agent-linux-w2b, held only because it predates the
standards of 15 Dec): the same change with the `Co-authored-by: sisyphus-dev-ai` trailer removed. So the PR needs a
force-push of one commit (item kind `pr-revision`, tree unchanged), a new body and the one-sentence disclosure.

Decided by Claude Opus 5.5 (this lane) as code author. The change was written by Claude Opus 5.5 on 12 Dec (lane EXP-U12-ver,
attribution record) and kept by Claude Fable 5.2 on 14 Dec (w2b DECISION.md).

## The problem

On Xfce templates, a qube that the policy lets call `qubes.OpenInVM` on another qube can run a command there by sending a file
named `*.desktop`, also with `--view-only`: `xdg-open` picks `exo-open` because `XDG_CURRENT_DESKTOP` from the session wins
over the `DE=generic` that `qubes-open` exports, and `exo-open` runs the entry's `Exec=` line whatever the file mode.

## Why the code stays

- Owner: `qubes-rpc/qubes-open` is the one place that hands a received file or URL to the desktop's opener; `vm-file-editor`
  (for `qubes.OpenInVM`) and `qubes.OpenURL` both call it. The check sits there, before `xdg-open`, and nowhere else.
- Reuse: `xdg-mime query filetype` from xdg-utils, which all three packagings already require and the repository already
  calls (`misc/set-default-text-editor`). The refusal is a line on stderr and exit status 1, which `vm-file-editor` already
  turns into its error dialog.
- Size: 1 file, 8 insertions (a three-line comment, a four-line `if`, a blank line). No helper, no packaging change.
  `xdg-mime query filetype`: 0 places on base, 1 on head.
- It refuses one MIME type the desktop itself reports, not a list of extensions (the maintainer of the Windows agent
  preferred an allow-list over a denylist of extensions, QubesOS/qubes-core-agent-windows#21; here there is a single launcher
  type, not a list).
- Style: POSIX `sh`, `[ ... = ... ]`, error on stderr, as the file does. CI's shellcheck line is clean.

## Tests and the commit split

The PR has no test, so there is nothing to split: one commit. The repository has no test for `qubes-open` or the other
`qubes-rpc` shell scripts, and the behaviour depends on the template's MIME database and desktop opener; it is shown live on
Fedora 44 and Debian 13 Xfce templates (published proof, same tree). A unit test would be a new test file and spec entry
for an 8-line fix; I leave that to a maintainer's request.

## Checks on this tree

- `./run-tests` (35 OK) and CI's shellcheck line (113 files, clean) on main and on `032b7322`: `ci/logs/` of this lane.
- Shape round: council RV3CAL-715 round 1 on tree `ed0ed97a` (this lane).
- `git diff --shortstat` against main: posted head 1 file, 8 insertions; this commit the same.

## Not part of this PR

GNOME, KDE and Whonix templates, a disposable target and a .deb build were not run (proof README, "Not covered").
