# Council RV3CAL-715-PROSE, round 1 (prose, QubesOS/qubes-core-agent-linux), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 15 cuts applied, 0 not found | - | - | 56 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RV3CAL-715-PROSE/round-1/cut-body-r1.md` (15 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A compromised qube that the policy lets call `qubes.OpenInVM` on another qube can run a command of its choice in the target qube, as the target's user, by sending a file named `*.desktop`." WITH "A compromised qube allowed to call `qubes.OpenInVM` on another qube can send a `*.desktop` file to run a command of its choice as the target's user."
- REPLACE "I showed this on Qubes OS 4.3.2 with qubes-core-agent 4.3.48: `qvm-open-in-vm --view-only report.desktop` ran the file's `Exec=` line in qubes based on the Fedora 44 and Debian 13 Xfce templates." WITH "On Qubes OS 4.3.2 with qubes-core-agent 4.3.48, even `--view-only` ran the file's `Exec=` line on Fedora 44 and Debian 13 Xfce qubes."
- REPLACE "The target has to run an Xfce session, which is the case in the default Fedora and Debian templates." WITH "The target must run Xfce, the default on Fedora and Debian templates."
- REPLACE "The default policy asks before such a call to a non-disposable qube, but the prompt doesn't show the file name." WITH "For non-disposable targets, the default policy asks for confirmation without showing the file name."
- REPLACE "A disposable target needs no confirmation, but there the command runs only inside the new disposable." WITH "Disposable targets need no confirmation, but the command runs only in the new disposable."
- REPLACE "`qubes-open` exports `DE=generic`, but `xdg-open` checks `XDG_CURRENT_DESKTOP` first, and the session sets it." WITH "`qubes-open` exports `DE=generic`, but `xdg-open` checks the session's `XDG_CURRENT_DESKTOP` first."
- REPLACE "So on Xfce, `xdg-open` hands the file to `exo-open`, which runs the `Exec=` line of a local `.desktop` file instead of opening it." WITH "On Xfce it calls `exo-open`, which runs a local `.desktop` file's `Exec=` line instead of opening the file."
- REPLACE "With this change, `qubes-open` refuses any file that `xdg-mime query filetype` reports as `application/x-desktop` before `xdg-open` runs. It prints a line on stderr and exits with status 1." WITH "Before calling `xdg-open`, `qubes-open` now rejects files that `xdg-mime query filetype` identifies as `application/x-desktop`. It writes to stderr and exits with status 1."
- DELETE "A desktop entry is a launcher, not a document."
- REPLACE "The refusal applies on every desktop, so on GNOME or KDE a received `.desktop` file is now refused instead of opened. `*.DESKTOP` and `*.kdelnk` files have the same MIME type and are refused too." WITH "All desktops now reject these files, including GNOME and KDE, which previously opened them. This also covers `*.DESKTOP` and `*.kdelnk`, which share the MIME type."
- REPLACE "This is the Linux side of QubesOS/qubes-issues#11364. I said there that Linux qubes were not affected, and that was wrong for Xfce templates." WITH "I was wrong to say in QubesOS/qubes-issues#11364 that Linux qubes were unaffected: Xfce templates are affected."
- REPLACE "On 12 Dec 2026 I made real `qvm-open-in-vm` calls on Qubes OS 4.3.2, from a Fedora 44 Xfce qube to Fedora 44 Xfce and Debian 13 Xfce qubes, with an `allow` policy and this exact tree." WITH "On 12 Dec 2026 I tested this tree on Qubes OS 4.3.2 with `qvm-open-in-vm` from Fedora 44 Xfce to Fedora 44 Xfce and Debian 13 Xfce qubes under an `allow` policy."
- REPLACE "On Fedora I used an RPM built from v4.3.48 plus this commit, and on Debian I copied the patched script over the packaged one." WITH "I installed an RPM built from v4.3.48 plus this commit on Fedora and replaced the packaged script on Debian."
- REPLACE "I didn't test GNOME, KDE or Whonix templates, a disposable target, or a .deb build, and `./run-tests` and CI's shellcheck line pass." WITH "I didn't test GNOME, KDE or Whonix templates, a disposable target or a .deb build. `./run-tests` and CI's shellcheck line pass."
- REPLACE "The test file's `Exec=` line wrote the output of `id` to a marker file in the target's home. `marker=` shows what the target had afterwards." WITH "The test file's `Exec=` line wrote `id` output to a file in the target's home. `marker=` shows its contents or absence."

### Reader

1. Opening a file from another qube can run a command as the receiving qube's user, even in view-only mode. The change blocks desktop entry files before handing them to the desktop's file opener.

2. Users receiving files through `qubes.OpenInVM` in Xfce qubes are affected, including those using the default Fedora and Debian templates. The confirmation prompt doesn't show the filename. For disposable targets, execution is confined to the new disposable.

3. `qubes-open` rejects files identified as `application/x-desktop` on all desktops, prints an error and exits with status 1. URL handling stays unchanged.

4. `DE=generic` doesn't override the desktop session's setting, and read-only permissions don't prevent Xfce from running the command. Checking the MIME type covers several filename extensions. The text doesn't explain why GNOME and KDE should also lose the ability to open these files.

5. I'd check whether the MIME check and Xfce agree on what constitutes a desktop entry, what happens when MIME detection fails, and whether the behavior change on GNOME and KDE is intentional and acceptable.

6. I skimmed these sentences:
   - “The received file's mode (0600, or 0400 with `--view-only`) makes no difference.”
   - “It writes to stderr and exits with status 1.”
   - “Written with AI assistance: AI models found the bug, wrote the patch and this description, and ran the tests on Qubes OS 4.3.2, with no step done by hand (the proof page names the model for each step).”

7. Yes. I'd want to see the before-and-after results on both Xfce templates and confirm that ordinary files and URLs still open correctly.
