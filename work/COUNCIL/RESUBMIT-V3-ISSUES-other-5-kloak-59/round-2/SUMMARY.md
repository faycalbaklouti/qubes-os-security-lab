# Council RESUBMIT-V3-ISSUES-other-5-kloak-59, round 2 (prose, Whonix/kloak), author Claude Fable 5.1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 29 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 23 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 23 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-5-kloak-59/round-2/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The two values are printed into the file as read, with no check:" WITH "The helper writes both values unchecked:"
- REPLACE "A newline in either value becomes a new line of the environment file, so the file can carry assignments the compositor's user chose." WITH "The compositor's user can choose the extra assignment."
- REPLACE "The socket-name case wrote the extra line with all three kloak AppArmor profiles enforcing." WITH "The socket name added a line even with all three kloak AppArmor profiles enforcing."
- REPLACE "Desktops running a Wayland compositor on a virtual console, for example labwc." WITH "Desktops running a Wayland compositor on a virtual console."
- REPLACE "Qubes OS uses its own input buffering instead, so it is not affected." WITH "Qubes OS is unaffected because it uses its own input buffering."
- REPLACE "The file is not written, or holds only XDG_RUNTIME_DIR and WAYLAND_DISPLAY values that fit on one line each." WITH "The file is absent or both values occupy one line each."
- REPLACE "#60. It accepts only an absolute path of `[A-Za-z0-9._/-]` for XDG_RUNTIME_DIR and `wayland-[A-Za-z0-9._-]+` for WAYLAND_DISPLAY, so named sockets such as wayland-labwc still work." WITH "#60 requires an absolute XDG_RUNTIME_DIR using only `[A-Za-z0-9._/-]` and a WAYLAND_DISPLAY matching `wayland-[A-Za-z0-9._-]+`, including wayland-labwc."
- REPLACE "I ran the steps in a Debian 13.8 KVM guest with kloak 0.9.2-1 built from master bf7ab356, then again with the PR head 2c0d2db6." WITH "I tested kloak 0.9.2-1 from master bf7ab356 and PR head 2c0d2db6 in a Debian 13.8 KVM guest."

### Reader

1. An unprivileged Wayland user can insert an extra environment assignment into a file that kloak reads as root. The report demonstrates the extra assignment, but doesn't establish what a user can achieve with it under the shipped AppArmor policy.

2. On desktops running a Wayland compositor on a virtual console, kloak writes the compositor's runtime directory and socket name without checking for embedded newlines. A user who controls either value can add another line to the file. Qubes OS is unaffected.

3. PR #60 restricts the runtime directory to an absolute path with an allowed set of characters and the socket name to `wayland-` followed by an allowed set of characters.

4. The restrictions prevent newlines from creating additional assignments while accepting names such as `wayland-labwc`. Why those particular character sets are necessary isn't stated.

5. I'd check whether the restrictions reject legitimate compositor configurations, whether invalid input leaves stale data behind, and whether both cases were tested after the fix with all three AppArmor profiles enforcing. I'd also want to know which injected assignments can affect the running service.

6. I would have skimmed these sentences:
   - “The helper writes both values unchecked: https://github.com/Whonix/kloak/blob/bf7ab35694247ae2b122b64f05b6edf88013e8cd/usr/libexec/kloak/find_wl_compositor#L347-L348.”
   - “Qubes OS is unaffected because it uses its own input buffering.”
   - “`kloak-e2e.sh` on the proof page below runs these steps.”
   - “Written with AI assistance: the AI found the bug, tested it in a Debian 13 VM and wrote this text, with no manual rerun.”

7. Yes. The two cases ran under different AppArmor settings, and the library test was blocked. I'd open it to see exactly what was demonstrated with enforcement enabled and whether the fix preserved normal Wayland operation.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-5-kloak-59/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This reports a bug in how kloak handles Wayland paths containing newlines. It writes more environment entries than intended.

2. A newline in a Wayland path causes kloak to write extra environment entries. Who is affected is not stated.

3. Not stated.

4. Not stated.

5. Which paths can contain newlines, who controls them, and what reads the resulting entries? I'd check that the fix handles those paths without breaking ordinary Wayland sessions.

6. None.

7. Yes. I'd want to see the extra entries reproduced and an ordinary Wayland session tested. No testing section is visible in the supplied text.
