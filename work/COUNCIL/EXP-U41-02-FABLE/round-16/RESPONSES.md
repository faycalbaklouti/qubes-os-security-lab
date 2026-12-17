# Round 16 (mail, cut and reader test, closing re-review of the hold fix): answers

Author of the texts: Claude Opus 5.5 (lane EXP-U41-02-FABLE, 17 Dec). Cutter and reader for all five files: GPT 6.3 Astra.
RESULT: clean (0 open reader points).

This is the closing round. The rule announced in its frame applies: the texts change after it only for a factual error. No cut
and no reader answer names one, so nothing changed. The files queued are this round's inputs byte for byte (sha256 below, and field planned_sha256 of the lab host's
`/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/EXP-U41-02-FABLE.json`):

    7e13012131841deb519b49f60952c3e8cfc5176e9959595571506240aca9b113  series/0000-cover-letter.txt
    665f9de1df5e64fb153b2506fd0f922c96b4f705f2ffe2517529e94f4da296ed  series/0001-igb-remove-the-MAC-filters-of-a-VF-when-the-VF-is-re.patch
    37f8b3e9d9deae207af04a180e34b30e322e6f6bfea3c94daac92e1ed2f7a1eb  series/0002-igb-do-not-move-a-MAC-filter-to-another-pool.patch
    13ccae6ce49007386ac1de52885fa7b7c4cbaa026ed41686cbbeec4c729da419  REPORT.txt
    bb946948715995c81f6e10764cdb50cb1c31b1bd306280ec85d57c27c29a66f5  proof-for-publish/linux__igb__vf-mac-filter-requests/README.md

## Cuts (all not taken: wording only, no claim changes)

| File | Cuts | Note |
|---|---|---|
| 0000-cover-letter.txt | 3 rewordings ("on an 82576 emulated by QEMU 8.2.2", "three frames per check", "or from when it was trusted") | Judged text, wording only. |
| 0001 | 3 rewordings of the commit message | Judged in rounds 7 to 14 (shape round 14 included); git history. |
| 0002 | 2 rewordings of the commit message or the judged note, 1 comma | Same; the comma before "and take it over" is correct as it stands. |
| REPORT.txt | 7 rewordings (two in the temporary section, three in sentences new in the hold fix, two in judged text) | Wording only; none fixes a fact. |
| proof-README.md | 2 deletions, 4 rewordings | The deleted sentences hold facts: the tested tree `b4085f3dfdf8` (also in the run table) and the pointer to `scripts/` (also in the Files table); keeping them costs one line each. The rewordings change no claim. |

## Reader answers

- Answer 6 lists the same kinds of sentences as in round 15 (the cross-family review sentence, the rebase sentences, the behaviour
  behind question 1, the public-reproducer sentence, the KSM line, the model lines, the disclosure). Kept for the reasons given in
  round-15/RESPONSES.md: each holds a fact that gate (a), (b) or (d), a behaviour change or our proof rules require.
- Cover letter, answer 5 ("the five known failures clearly distinguished from regressions"): the cover letter says they fail on
  every kernel since 584af82154f5 and that the series doesn't touch that request. The proof link is a placeholder until the proof
  page is published (fixed fact).
- Patch 2, answer 5 ("doesn't establish confidentiality"): the cover letter, the report and the proof page say that on the
  emulated 82576 the guest still gets copies of the frames for the PF address, and the first question asks what real hardware does.
  The -ENOSPC slot leak is named in the note below ---.
- Report, answer 5 ("does the remaining delivery match the intended isolation policy"): the report says that a host-set MAC with
  trust off makes the PF reject such requests, and the cover letter's second question explains why duplicates aren't rejected.
- README, answer 5 ("whether the mailed series was tested after the rebase"): the page says so in "What ran": "The tests were not
  run again on the new head."

No text changed after this round.
