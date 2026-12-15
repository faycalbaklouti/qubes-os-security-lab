# Context for the shape review: QubesOS/qubes-core-agent-linux#715, final tree

The artifact is `0001-qubes-open-refuse-to-open-desktop-entries.patch`: the one commit (032b7322) that would replace
the PR's single commit (eb8df404). It sits on main 573c5c05. Its tree is
ed0ed97a857e6f21a25967663a565b6c7331fb69, the same tree as the posted PR head. Only the commit message differs: the
tool co-author trailer is gone. This is the tree that would ship.

## Read-only material on this host

- The tree: /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/work/pr715 (commit 032b7322). The base:
  /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/work/repo (main 573c5c05). Don't edit either; search them as you like.
- The touched file in full: qubes-rpc/qubes-open (34 lines with the change; the added lines are 8-15).
- Its two callers: qubes-rpc/vm-file-editor.c line 203 (`qubes.OpenInVM`: the file sent by the calling qube, saved
  under a sanitized name with mode 0600, or 0400 with `--view-only`) and qubes-rpc/qubes.OpenURL line 9 (a URL that
  starts with http://, https:// or ftp://).
- History of the file: `git log -- qubes-rpc/qubes-open` in the base. 67964102 (2021) and 394e9735 (2026, PR #642)
  are the maintainers' workarounds for exo-open and kde-open not waiting for the viewer; both keep the desktop's
  own opener in use.

## The problem

On Xfce templates `xdg-open` hands files to `exo-open`, because `XDG_CURRENT_DESKTOP=XFCE` set by the session wins
over the `DE=generic` that qubes-open exports. `exo-open` treats a local file whose name ends in `.desktop` as a
launcher and runs its `Exec=` line, whatever the file mode. So a qube that may call `qubes.OpenInVM` on another qube
can run a command there by sending a file named `*.desktop`, even with `--view-only`. The default policy asks the
user before a call to a non-disposable qube, and the prompt doesn't show the file name; a disposable target is
allowed without asking, and there the command runs only inside the new disposable.

On the Windows side of the same service (QubesOS/qubes-issues#11364, QubesOS/qubes-core-agent-windows#21) the
maintainer declined a list of blocked file extensions and the fix became a configured editor started directly.

## What the diff contains, in full

Eight added lines in qubes-rpc/qubes-open, before the existing `xdg-open` call: a three-line comment, and a check
that refuses a file whose MIME type, as `xdg-mime query filetype` reports it, is `application/x-desktop` (message on
stderr, exit status 1). `git diff --shortstat` against main: 1 file changed, 8 insertions(+), for the posted head
and for this commit alike.

What happens around it: for a URL, `xdg-mime query filetype` finds no such file and prints nothing, so
`qubes.OpenURL` behaves as before. With exit status 1, vm-file-editor shows its existing dialog "Unable to handle
mimetype of the requested file (exit status: 256)!" in the target qube.

## Results on this tree

- CI's test job commands in a Fedora 44 container (`./run-tests`, then CI's shellcheck line, which covers
  qubes-open): 35 tests pass and shellcheck is clean over 113 files, on main and on this commit
  (/srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/out/ci-logs/). The repository has no unit test for qubes-open.
- Live, nested Qubes OS 4.3.2, real `qvm-open-in-vm` calls from a fedora-44-xfce qube into the Xfce session of a
  target qube. Target on fedora-44-xfce with the released qubes-core-agent 4.3.48: the `Exec=` line of
  `report.desktop` ran (with and without `--view-only`). With an RPM of v4.3.48 plus this change: refused, the
  dialog appeared, nothing ran. The same on debian-13-xfce (there the patched script was copied over the packaged
  one). `.txt`, `.html`, `.pdf` and `.png` files opened in the same viewers before and after.
  https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cd09e801f9a4bca6ba639a3c441d1afec12084c0/proofs/QubesOS__qubes-core-agent-linux__qubes-open-desktop-entry/README.md
- Not run: GNOME, KDE and Whonix templates, a disposable target, and `qubes.OpenURL` live (the URL case was checked
  with xdg-utils 1.2.1 in a Debian 13 container).

## Mechanical gate (style-check --kind shape, on this tree)

size: 8 changed non-test code lines. No warning.

## Who wrote it

Claude Opus 5.5 wrote the change on 12 Dec. Claude Fable 5.2 reviewed it as code author on 14 Dec and proposes to
keep it unchanged.
