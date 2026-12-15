# RCALW2B-715 round 1 (shape, tree ed0ed97a857e6f21a25967663a565b6c7331fb69): answers

Author of the answers: Claude Fable 5.2, 14 Dec 2026. Result of the round: clean, no blocking point (GPT 6.3 Astra:
ship; Gemini 4 Neon: ship; Gemini 4 Carbon: ship). The Claude Fable 5.2 critic ended without a review and counts as
not done. The code was written by Claude Opus 5.5, so the three valid critiques come from two other model families.
The tree is unchanged after this round.

`git diff --shortstat` against main before and after the round: 1 file changed, 8 insertions(+).

## GPT 6.3 Astra (ship)

- NON-BLOCKING, the refusal applies on every desktop, and the live results cover Fedora and Debian Xfce only: agreed,
  no change. FACTS.md says both: the check is not limited to Xfce, and GNOME, KDE and Whonix templates were not run.
- NON-BLOCKING, the check belongs in the shared opener and is the only MIME lookup: agreed, no change. Recorded for
  C3.7: `xdg-mime query filetype`: 0 places on base, 1 on head.
- NON-BLOCKING, nothing to reuse and nothing to delete: agreed.
- NON-BLOCKING, the lookup also runs for URLs, and the URL case ran in a container only: agreed, no change. FACTS.md
  limits the claim to files that `xdg-mime` reports as `application/x-desktop` and gives the URL check its tier
  (container, xdg-utils 1.2.1).

## Gemini 4 Neon (ship)

- Answer 5, behaviour beyond Xfce (`*.kdelnk`, GNOME and KDE, where such a file opened in a text editor before; one
  more `xdg-mime` process per `qubes.OpenURL` call): recorded in FACTS.md as the behaviour change of the fix.
- NON-BLOCKING, `echo` with the file name interprets backslash escapes under dash when qubes-open is called directly
  with a backslash in the name; optionally print only the static text: **rejected, the tree stays.**
  - On the qrexec path the name can't contain a backslash: vm-file-editor replaces every character outside
    `0-9A-Za-z._-+@` with `_` before it runs qubes-open (qubes-rpc/vm-file-editor.c lines 101-119).
  - `qubes.OpenURL` passes only http, https and ftp URLs. For those `xdg-mime query filetype` prints nothing, so the
    branch with the `echo` isn't reached.
  - What is left is a user running qubes-open by hand on their own file. The escape then only changes how their own
    message is printed.
  - The name says which file was refused, and a change here would be a new tree with a new proof for no behaviour
    that a caller sees.

## Gemini 4 Carbon (ship)

- Answer 5, uppercase `*.DESKTOP`, `*.kdelnk` and symlinks to desktop entries are refused too: recorded in FACTS.md.
- NON-BLOCKING, `style-check --kind commit-msg` warns about the `qubes-open:` prefix; keep the subject and record
  one sentence: accepted, no change. The prefix is the one marmarek used on this file (dca52659 "qubes-open: switch
  from mimeopen to xdg-open", 67964102 "qubes-open: wait for children processes too"); the sentence is in the lane
  note.

## Claude Fable 5.2

No review (the session ended after its first line). Not counted.

## Result

Shape review: ship, for tree ed0ed97a857e6f21a25967663a565b6c7331fb69 (commit 032b7322). No further round.
