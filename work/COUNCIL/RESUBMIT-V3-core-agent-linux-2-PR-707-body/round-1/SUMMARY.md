# Council RESUBMIT-V3-core-agent-linux-2-PR-707-body, round 1 (prose, QubesOS/qubes-core-agent-linux), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 33 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-agent-linux-2-PR-707-body/round-1/cut-body-r1.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "In Debian qubes, the printer tray applet of system-config-printer starts at login even when the cups service is disabled, which is the default, and no local CUPS runs." WITH "In Debian qubes, the system-config-printer tray applet starts at login even with cups disabled (the default) and no local CUPS running."
- REPLACE "control-printer-icon.sh is meant to hide the applet in that case. But systemd runs it only after cups.service starts, so with the service disabled it never runs." WITH "systemd runs control-printer-icon.sh only after cups.service starts, so the script never gets to hide the applet when cups is disabled."
- REPLACE "Add an autostart drop-in that starts the applet only if /run/qubes-service/cups exists." WITH "Start the applet only if /run/qubes-service/cups exists, using an autostart drop-in."
- DELETE "With the cups service enabled, the applet starts as before."
- REPLACE "A user's own copy of the autostart entry still takes priority." WITH "User autostart entries still take priority."
- DELETE "A separate commit adds a unit test for the entry."
- REPLACE "I tested on Qubes OS 4.3.2 with the debian-13-xfce template, which has system-config-printer 1.5.18-4." WITH "I tested on Qubes OS 4.3.2 with debian-13-xfce (system-config-printer 1.5.18-4)."
- REPLACE "I built qubes-core-agent 4.3.48 packages from release4.3 with and without the drop-in, and the drop-in file is identical to the one in this PR." WITH "I built qubes-core-agent 4.3.48 packages from release4.3 with and without a drop-in identical to this PR's."
- REPLACE "With cups off, applet.py was running 25 s after the session started without the drop-in, and it did not start with it." WITH "With cups off, applet.py was running 25 s after login without the drop-in but did not start with it."
- REPLACE "With the cups service enabled, it started as before." WITH "With cups on, it started as before."

### Reader

1. This fixes the printer tray applet starting unnecessarily in Debian qubes. The applet should follow the qube’s `cups` service setting.

2. Debian qube users get a printer tray icon at login even when CUPS is disabled, which is the default. The script that hides it only runs after CUPS starts.

3. An autostart drop-in checks for `/run/qubes-service/cups` before starting the applet. User autostart entries retain priority.

4. Checking at login works even when CUPS never starts. The Evolution alarm notifier already uses the same approach.

5. I’d check that the service flag exists before desktop autostart runs, that enabling CUPS still starts the applet, and that a user’s explicit autostart override still works.

6. I skimmed these sentences:
   - “qubes-core-agent recommends system-config-printer, so Debian templates usually have it.”
   - “Written with AI assistance: AI models found the problem, wrote the change, the test and this description, and ran the live test on bare-metal Qubes OS 4.3.2 and the repository's tests in a container, with nothing checked by hand.”

7. Yes. I’d want to see whether the live test covered an actual desktop login with CUPS both disabled and enabled, and whether it checked the user override.
