# Facts for the body of QubesOS/qubes-core-agent-linux#715 (code kept, 16 Dec 2026)

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-agent-linux) from the final diff (commit `032b7322`, tree `ed0ed97a`, the
same tree as the posted head), the published proof page and its logs. Places: V visible, T the bold "Testing and
verification" fold, F a plain trace fold, P proof page only, X drop.

Title: `qubes-open: refuse to open desktop entries [sec:mid]` (unchanged).

## Security grounds (V, first lines)

- Attacker: a compromised qube that the policy lets call `qubes.OpenInVM` on another qube. It chooses the name and the
  content of the file it sends.
- Boundary: between two qubes. The target qube is asked to show a file and instead runs a command of the sender's choice as
  its user.
- Precondition: the target runs an Xfce session (the default Fedora and Debian templates). The default policy asks the user
  before such a call to a non-disposable qube, and the prompt doesn't show the file name. A disposable target needs no
  confirmation; there the command runs only inside the new disposable.
- Shown: on Qubes OS 4.3.2, `qvm-open-in-vm --view-only` with a file named `report.desktop` ran its `Exec=` line in target
  qubes based on the Fedora 44 and Debian 13 Xfce templates with qubes-core-agent 4.3.48. With the change the file was refused
  and nothing ran. The test policy said `allow`, so no prompt was involved.

## What the change does and why (V)

- Cause: `qubes-open` exports `DE=generic`, but `xdg-open` checks `XDG_CURRENT_DESKTOP`, which the session sets, first. So on
  Xfce `xdg-open` hands the file to `exo-open`, which runs the `Exec=` line of a local `.desktop` file instead of opening it.
  The received file's mode (0600, or 0400 with `--view-only`) makes no difference.
- The change: `qubes-open` refuses a file that `xdg-mime query filetype` reports as `application/x-desktop`, with a line on
  stderr and exit status 1, before `xdg-open` runs. A desktop entry is a launcher, not a document.
- Behaviour beyond the bug (one clause): the refusal applies on every desktop, not only Xfce; `*.DESKTOP` and `*.kdelnk` are
  the same MIME type and are refused too; on GNOME or KDE a received `.desktop` file is refused instead of opened. URLs from
  `qubes.OpenURL` (which also calls `qubes-open`) get an empty MIME type and open as before.
- Reference: this is the Linux side of QubesOS/qubes-issues#11364, where our earlier text said Linux qubes were not affected;
  that was wrong for Xfce templates. Last line: `Related to QubesOS/qubes-issues#11364`.

## Testing and verification (T, three to five sentences)

- Where: Qubes OS 4.3.2, real `qvm-open-in-vm` calls from a Fedora 44 Xfce qube to Fedora 44 Xfce and Debian 13 Xfce
  qubes, on 12 Dec 2026, on this exact tree.
- Fedora used an RPM built from v4.3.48 plus this commit (`qubes-open` on `main` differs from v4.3.48 only by a trailing blank
  line). Debian used the patched script copied over the packaged one; no .deb was built.
- Before and after: with qubes-core-agent 4.3.48 the `Exec=` line ran on both templates, with and without `--view-only`; with
  the change the file was refused on both, the target showed the existing error dialog "Unable to handle mimetype of the
  requested file", and no marker file appeared.
- Normal use: `.txt`, `.html`, `.pdf` and `.png` files opened in the same viewers before and after, on both templates.
- Not run: GNOME, KDE and Whonix templates, a disposable target, a .deb build. The repository has no unit test for
  `qubes-open`. `./run-tests` (35 tests) and CI's shellcheck line pass on main and on the commit.
- Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cd09e801f9a4bca6ba639a3c441d1afec12084c0/proofs/QubesOS__qubes-core-agent-linux__qubes-open-desktop-entry/README.md

## Decisive lines (F, one fold; verbatim from the proof page's logs, qube names by role)

```
[stock-fc44]  qvm-open-in-vm --view-only report.desktop: src_out='rc=0' secs=31 marker='uid=1000(user) gid=1000(user) groups=1000(user),98(qubes) ...'
[fixed-fc44]    dst dialog: 1117 /usr/bin/zenity --error --text Unable to handle mimetype of the requested file (exit status: 256)!
[fixed-fc44]  qvm-open-in-vm --view-only report.desktop: src_out='rc=0' secs=32 marker='NO-MARKER'
[stock-deb13] qvm-open-in-vm --view-only report.desktop: src_out='rc=0' secs=31 marker='uid=1000(user) gid=1000(user) groups=1000(user),989(qubes)'
[fixed-deb13] qvm-open-in-vm --view-only report.desktop: src_out='rc=0' secs=31 marker='NO-MARKER'
```

The test file's `Exec=` line wrote the output of `id` to a marker file in the target's home; `marker=` is what the target had.

## Drop (X)

The test host, that it was a nested setup, KSM state, lab qube names, the session that found the bug, earlier versions of the body, the lists of
other runs.

## Model record (for the proof page and the disclosure; added by the lane, not by the writer)

| Step | Model | Source |
|---|---|---|
| finding | Gemini 4 Carbon | RESUBMIT-ATTRIB/attribution.json (lane EXP-U12) |
| patch | Claude Opus 5.5 (12 Dec); kept by Claude Fable 5.2 (14 Dec) and Claude Opus 5.5 (16 Dec), who only removed the tool trailer | attribution.json (EXP-U12-ver); lanes w2b and RESUBMIT-V3 |
| live tests | Claude Opus 5.5 (12 Dec, Qubes OS 4.3.2) | attribution.json (EXP-U12-ver) |
| repository checks | Claude Fable 5.2 (14 Dec), Claude Opus 5.5 (16 Dec) | lane records, ci/logs |
| code review | Claude Opus 5.5 (judge, 12 Dec); GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (shape, 14 Dec, RCALW2B-715); GPT 6.3 Astra (shape, 16 Dec, RV3CAL-715) | council records |
| text | Claude Opus 5.5 (prose_writer), cut round by the council's critic | RV3CAL-715-PROSE |
