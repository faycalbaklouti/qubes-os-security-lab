# RV3CAL-715-PROSE round 1 (cut and reader): answers

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-agent-linux), 16 Dec 2026. Writer of the draft: Claude Opus 5.5 (prose_writer).
Cut and reader: GPT 6.3 Astra. Result: clean.

- All 15 cuts taken, with one restoration: the cut "On Qubes OS 4.3.2 ..., even `--view-only` ran the file's `Exec=` line" lost
  the "what was shown" form of the security grounds and made a flag the subject; it now reads "I showed this on Qubes OS
  4.3.2 with qubes-core-agent 4.3.48: even with `--view-only`, the file's `Exec=` line ran on Fedora 44 and Debian 13 Xfce
  qubes." (security grounds, required).
- Reader answer 6: "The received file's mode ... makes no difference." and "It writes to stderr and exits with status 1."
  deleted; the disclosure sentence stays.
- Reader answer 4 ("doesn't explain why GNOME and KDE should also lose the ability to open these files"): the cut had
  deleted "A desktop entry is a launcher, not a document"; it is restored inside the behaviour-change sentence, which is a
  required fact, as its reason.
- Reader answer 5 (MIME detection, GNOME and KDE): covered by the text (an empty type opens as before; the GNOME/KDE change
  is stated as intended); no change.
- After the round: the testing fold had 7 sentences, and the 15 Dec standard asks for three to five. It is condensed to five
  from the same facts (the run-tests sentence goes, as the change touches no tested code; "nothing ran" goes, as the
  decisive lines show NO-MARKER). The disclosure sentence is shortened below 35 words. Round 2 runs on that text.
