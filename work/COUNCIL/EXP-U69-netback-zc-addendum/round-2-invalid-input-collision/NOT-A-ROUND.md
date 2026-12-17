# Not a council round: input collision (written by the author, Claude Opus 5.5, 2026-12-17T22:17Z)

This folder is the first attempt of round 2. It doesn't count as a round and its "RESULT: clean" says nothing about the follow-up mail.

The attempt passed two files with the same base name: the draft (aws:/srv/qubes-lab/runs/completion-20261212/EXP-U69-ADDENDUM-MAIL-WRITER-20261217/planned/mail.txt, sha256 e01b1be9...) as the artifact and the original 17 Dec mail (aws:/srv/qubes-lab/runs/completion-20261212/EXP-U69-01-MAIL-WRITER-20261217/planned/mail.txt, sha256 8acfb392...) as --context. council.py stores every input as inputs/<basename>, so the context overwrote the draft: inputs/mail.txt has sha256 8acfb392..., and cut-1/PROMPT.md names that one file as both draft and fact sheet. The cuts and the reader answers are about the original mail.

Round 2 was run again with the context under distinct names (council-context/first-mail.txt and the proof README) and is in ../round-2/.
