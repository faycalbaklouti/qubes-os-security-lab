# QubesOS/qubes-core-agent-linux#715: decision

**Keep the code.** The tree stays ed0ed97a857e6f21a25967663a565b6c7331fb69, the tree of the posted head eb8df404.
Only the commit message changes: the tool co-author trailer is removed (commit 032b7322, same author, unsigned).

Decided by Claude Fable 5.2 as code author on 14 Dec 2026. The change itself was written by Claude Opus 5.5 on 12 Dec.

## What the PR is for

A qube that may call `qubes.OpenInVM` on a qube with an Xfce session can run a command there by sending a file named
`*.desktop`, also with `--view-only`. `xdg-open` hands the file to `exo-open`, which runs its `Exec=` line whatever the
file mode. The PR title has carried `[sec:mid]` since 14 Dec 21:05 UTC, when a judge added the grounds paragraph.

## Why the code stays

1. Owner. `qubes-rpc/qubes-open` is the one place that hands a file or URL to the desktop's opener. Both callers go
   through it: `vm-file-editor` for `qubes.OpenInVM` (vm-file-editor.c line 203) and `qubes.OpenURL` (line 9). The
   check is in that script, before `xdg-open`, and nowhere else.
2. What it reuses. `xdg-mime query filetype` from xdg-utils, which all three packagings already require
   (rpm_spec/core-agent.spec.in line 123, debian/control line 57, archlinux/PKGBUILD.in line 87) and which the
   repository already calls (misc/set-default-text-editor line 3). The error goes to stderr with exit status 1, and
   `vm-file-editor` already shows a dialog for a non-zero status (lines 208-220).
3. Siblings. `qubes.OpenURL` accepts only http, https and ftp URLs; `xdg-mime query filetype` prints nothing for
   them, so that path is unchanged. The Windows agent got a configured editor instead of a list of blocked
   extensions (QubesOS/qubes-core-agent-windows#21); here the check is on the MIME type the desktop itself reports,
   one type, not a list of extensions.
4. Size. 1 file changed, 8 insertions: a three-line comment, a four-line `if`, a blank line. I looked for a smaller
   form. Forcing the generic opener doesn't work, because `XDG_CURRENT_DESKTOP` set by the session wins over the
   `DE=generic` the script exports. Unsetting that variable would take every file type away from the desktop's own
   opener, which the script has waited for since 67964102 ("needed with exo-open on -xfce template"). I didn't try
   that variant.
5. One place per idea. `xdg-mime query filetype`: 0 places on base, 1 on head. No helper, no new file, no packaging
   change.
6. Style. POSIX `sh`, `[ ... = ... ]`, error on stderr, as the file and the guide ask. CI's shellcheck line is clean.
7. Tests. The repository has no unit test for this script, and a test would need a desktop session; the behaviour is
   shown live instead (see FACTS.md).

It is the change I would write. I would not print the file name with `echo` by default, but the name can't contain a
backslash on the qrexec path (round-1 answers), so that is not a reason to change the tree and redo the proof.

## What I checked on this tree

- `./run-tests` (35 tests) and CI's shellcheck line (113 files) in a Fedora 44 container, on main 573c5c05 and on the
  commit: both pass (ci-logs/main-573c5c05.txt, ci-logs/pr715-032b7322.txt).
- The posted head's tree equals this commit's tree: the PR's diff applied to main gives ed0ed97a.
- `style-check --kind commit-msg`: no failure. Two warnings: the prefix `qubes-open:` is not in the checker's list
  (marmarek's commits dca52659 and 67964102 on this file use it), and S11 on "--", which is the option
  `--view-only`.
- `style-check --kind shape`: 8 changed non-test code lines, no warning.

## Shape review

Council RCALW2B-715, round 1, `--kind shape`, on tree ed0ed97a857e6f21a25967663a565b6c7331fb69: clean. GPT 6.3 Astra,
Gemini 4 Neon and Gemini 4 Carbon say ship; the Claude Fable 5.2 critic gave no review and is not counted. Every
point is answered in round-1/RESPONSES.md. The code's author is Claude Opus 5.5, so the review comes from two other
model families.

## Size

`git diff --shortstat` against main: posted head 1 file changed, 8 insertions(+); this commit the same.

## Not part of this PR

- GNOME, KDE and Whonix templates and a disposable target were not run (FACTS.md, limits).
