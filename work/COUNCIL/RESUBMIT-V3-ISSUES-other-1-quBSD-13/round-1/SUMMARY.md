# Council RESUBMIT-V3-ISSUES-other-1-quBSD-13, round 1 (prose, BawdyAnarchist/quBSD), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 34 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-1-quBSD-13/round-1/cut-body.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "It does this by asking its own display for CLIPBOARD right after the user types a plain `v` or `Insert` in its window." WITH "The app requests CLIPBOARD from its own display right after the user types a plain `v` or `Insert` in its window."
- REPLACE "I reproduced this on FreeBSD 14.5 with two Xephyr nests, and the other nest's copy was served in 3 of 3 runs." WITH "On FreeBSD 14.5, the other nest's copy was served in all 3 runs."
- REPLACE "This needs the optional `xephyr-xclip` daemon to be running." WITH "This requires the optional `xephyr-xclip` daemon."
- REPLACE "The request has to come within 50 ms of the key, only the focused nest can be served, and a copy can be served for 20 seconds after it was made." WITH "Only the focused nest can receive the copy, within 50 ms of the keypress and 20 seconds of copying."
- REPLACE "This breaks the spec's own goal at" WITH "This violates"
- REPLACE "The cause is in the XI_RawKeyRelease branch. Lines 771 and 773 set" WITH "On XI_RawKeyRelease, lines 771 and 773 set"
- REPLACE "Until it's merged, the workaround is to not run the daemon." WITH "Until it's merged, don't run the daemon."
- REPLACE "I compared main (ff1a077) against the fix from #14, with 3 runs of each case:" WITH "I ran each case 3 times on main (ff1a077) and with #14:"
- REPLACE "I didn't test a real Xorg session with real jailed GUI apps, and I set up quBSD by hand instead of with the installer." WITH "I didn't test jailed GUI apps under Xorg. I installed quBSD by hand."
- REPLACE "Status of the other items from the first version of this issue: items 1, 2, 4 and 5 are fixed on main by" WITH "The original items 1, 2, 4 and 5 are fixed on main by"
- REPLACE "The question about it is in the 12 Dec comment." WITH "See the question in the 12 Dec comment."

### Reader

1. The optional `xephyr-xclip` daemon lets a focused jail read another jail's clipboard without an intentional paste. It remembers Ctrl and Shift as pressed even after the user releases them, so ordinary typing can authorize a paste.

2. Users running `xephyr-xclip` can expose copied text to an untrusted application in another jail. A normal Ctrl+C copy followed by typing `v` in that application's window can be enough.

3. PR #14 clears both modifier flags on key release by changing two assignments from 1 to 0.

4. The release handler currently sets the flags instead of clearing them. Correcting those assignments restores the intended distinction between ordinary typing and a paste shortcut.

5. I'd check that both plain `v` and `Insert` are denied after releasing their respective modifiers, and that genuine Ctrl+V and Shift+Insert pastes still work. I'd also ask how the reproducer meets the 50 ms deadline. Running the command manually after typing `v` seems impractical.

6. I would have skimmed the following sentences because they concern earlier findings unrelated to the clipboard bug:

   > The original items 1, 2, 4 and 5 are fixed on main by b934f99, ead4e21, ff1a077, d2f7fdf, 2f23ecd and e1a07c9.

   > Two low-priority points are still open.

   > First, exec.poststart still runs `chflags -fR schg` from the host on native paths inside the jail root without a symlink check ([exec.poststart#L32-L37](https://github.com/BawdyAnarchist/quBSD/blob/19a380f020bbe4329ff0e1ee1841b5d696db2156/usr/local/libexec/qubsd/exec.poststart#L32-L37)).

   > See the question in the 12 Dec comment.

   > Second, ops.sh mounts VM zvols with `-o rw` and no `nosuid,noexec`, which is hardening only.

7. Yes. I'd want to see how the timing was controlled, whether both modifier paths were tested, and whether legitimate pastes still worked after the fix.
