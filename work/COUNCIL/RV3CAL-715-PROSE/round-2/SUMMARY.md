# Council RV3CAL-715-PROSE, round 2 (prose, QubesOS/qubes-core-agent-linux), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r2.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 36 s |
| reader body-r2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r2.md

Cut text: `/srv/lanes/council/RV3CAL-715-PROSE/round-2/cut-body-r2.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I showed this on Qubes OS 4.3.2 with qubes-core-agent 4.3.48: even with `--view-only`, the file's `Exec=` line ran on Fedora 44 and Debian 13 Xfce qubes." WITH "With qubes-core-agent 4.3.48, the file's `Exec=` line ran on Fedora 44 and Debian 13 Xfce qubes even with `--view-only`."
- REPLACE "For non-disposable targets, the default policy asks for confirmation without showing the file name." WITH "For non-disposable targets, the default policy prompts without showing the file name."
- REPLACE "Before calling `xdg-open`, `qubes-open` now rejects files that `xdg-mime query filetype` identifies as `application/x-desktop`." WITH "`qubes-open` now rejects `application/x-desktop` files before calling `xdg-open`."
- REPLACE "A desktop entry is a launcher, not a document, so all desktops now reject these files, including GNOME and KDE, which previously opened them." WITH "Desktop entries are launchers, so the refusal applies to all desktops, including GNOME and KDE, which previously opened them."
- REPLACE "This also covers `*.DESKTOP` and `*.kdelnk`, which share the MIME type." WITH "`*.DESKTOP` and `*.kdelnk` share that MIME type."
- REPLACE "I was wrong to say in QubesOS/qubes-issues#11364 that Linux qubes were unaffected: Xfce templates are affected." WITH "I was wrong about Linux qubes in QubesOS/qubes-issues#11364: Xfce templates are affected."
- REPLACE "Other files (`.txt`, `.html`, `.pdf`, `.png`) opened in the same viewers as before." WITH "`.txt`, `.html`, `.pdf` and `.png` files opened in the same viewers as before."
- REPLACE "and the full logs are on the [proof page](PROOF_URL)." WITH "See the [proof page](PROOF_URL) for full logs."

### Reader

1. A qube with permission to open files in another qube can run commands there if the target uses Xfce. The patch blocks desktop launchers before the desktop environment gets a chance to execute them.

2. Users of Xfce qubes, including the default Fedora and Debian templates, can end up running a command supplied by a compromised source qube, even in view-only mode. The confirmation prompt for a non-disposable target doesn't show the filename. Disposables require no confirmation, but execution stays inside the new disposable.

3. `qubes-open` rejects files identified as `application/x-desktop` on every desktop, including GNOME and KDE. URL handling stays unchanged.

4. Setting `DE=generic` doesn't override Xfce's session settings. Rejecting launchers by MIME type avoids relying on how each desktop handles them and covers several filename extensions.

5. I'd check that the MIME detection agrees with what `exo-open` treats as a launcher, including when the filename and contents disagree. I'd also check whether refusing desktop entries on GNOME and KDE breaks any intended use.

6. I'd have skimmed these sentences:

   > With qubes-core-agent 4.3.48, the file's `Exec=` line ran on Fedora 44 and Debian 13 Xfce qubes even with `--view-only`.

   > I was wrong about Linux qubes in QubesOS/qubes-issues#11364: Xfce templates are affected.

   > Written with AI assistance: AI models found the bug, wrote the patch and this description and ran the tests on Qubes OS 4.3.2, and no step was done by hand.

7. Yes. I'd want to see the before and after results on both Xfce templates, which launcher variants were tested, and whether ordinary files and URLs still open.
