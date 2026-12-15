# EXP-U12-ver-qubes-open-desktop (judge JQ16-U12)

Posted: https://github.com/QubesOS/qubes-core-agent-linux/pull/715
Title: `qubes-open: refuse to open desktop entries [bug:mid]`
Commit: eb8df40478e1cab2900d419b6b7c37721b790e3f (signed C639016166787AC6, GitHub verified; code-signing check success).
Base main 573c5c057134; 1 file, +8. Branch faycalbaklouti:qubes-open-desktop-entry. Author reset to the key's noreply identity.

Upstream checks: no open PR touches qubes-rpc/qubes-open (#689 touches qvm-open-in-vm/desktop files, #684 adds
qubes-open-files which uses Gio default app -> panel-desktop-handler for x-desktop, not exo-open; not mentioned).
Mergeable.

Maintainer-view review of the 7-line check (kept as is):
- xdg-mime 1.2.1 `query filetype` runs check_input_file first, so URLs from qubes.OpenURL (which also calls
  qubes-open) fail fast with an empty result: no network lookup, behaviour unchanged. Added a sentence for this.
- exo-open 4.20 main.c launches when `g_str_has_suffix(arg, ".desktop")`; gio reports application/x-desktop for every
  `*.desktop` name regardless of content (pdfcontent.desktop), so the check covers exactly the exec trigger and also
  .DESKTOP/.kdelnk. Symlinks resolved (xdg_realpath). `-x` relative names: xdg-mime syntax error -> passes, but
  vm-file-editor passes absolute paths. Missing xdg-mime/gio -> empty -> stock behaviour (xdg-open is in the same package).
- Container check (Debian 13, xdg-utils 1.2.1-2, glib 2.84.4): JQ16-U12/edge-deb13.log, script edge.sh; included in fold 2.
- Tested file equals main + patch except main's trailing blank line (hash fff967ec... reproduced locally).

Priority: [bug:mid], not [sec:mid]. Real, live code execution in a persistent target with no viewer exploit and
despite --view-only, so not :low. But Qubes treats a qube that opens an untrusted file as exposed to it (disposables
recommended), the default policy asks for non-disposable targets, and on #11364 two community commenters already
argued that opening untrusted files is inherently risky; a sec tag would be contested and the sibling issue is bug:mid.

Body changes vs pr01-body.md: added the 5 decisive marker lines visibly with what the marker is; 4 trace folds merged
into 1 (all verbatim) + 1 fold of xdg-mime edge cases; added the qubes.OpenURL sentence and untested note; corrected
"qubes-open is the same on main" (trailing blank line); exo-open wording "file ending in .desktop".
Rendered page checked once.
