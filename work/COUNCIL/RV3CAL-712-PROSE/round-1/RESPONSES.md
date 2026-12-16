# RV3CAL-712-PROSE round 1 (cut and reader): answers

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-agent-linux), 16 Dec 2026. Writer of the draft: Claude Opus 5.5 (prose_writer).
Cut and reader: GPT 6.3 Astra. Result: clean.

- All 11 cuts taken, with two restorations of security grounds: the attacker's control ("an update mirror of a community
  Arch Linux template"; the cut had "one update mirror") and the sentence "I showed this on Qubes OS 4.3.2 with the published
  template." before the cut's two sentences on what pacman did.
- Reader answer 6: the two sentences on what pacman installed and refused stay (they are the "what was shown" ground); the
  disclosure sentence stays.
- Reader answer 5 ("how does the repair distinguish a published key from a legitimate private key below the ramfs?"): in a
  running template gpg writes secret keys into the ramfs, so a key file below it was created without the ramfs, as in the
  template build (FACTS.md 4a). The text says the repair handles every key file below the ramfs; no change.
- After the round: the testing fold had 8 sentences; condensed to five (three to five by the 15 Dec standard). The sentence on
  `PKGBUILD.install` being the same on v4.3.48 and main, and the container-case details, stay on the proof page. The
  disclosure sentence is shortened below 35 words. Round 2 runs on that text.
