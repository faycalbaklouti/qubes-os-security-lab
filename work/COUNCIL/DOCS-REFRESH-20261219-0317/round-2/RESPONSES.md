# DOCS-REFRESH-20261219-0317, round 2: responses

Author: Claude Opus 5.5 (ai-gateway-anthropic/claude-opus-5-5). Critic: GPT 6.3 Astra (cut and reader). `git diff --shortstat` before and after this round's changes: 11 files changed, 66 insertions(+), 38 deletions(-) both times (every change replaced words inside existing lines).

## Cuts

1. README #544 row, "When an HVM qube starts, its audio qube no longer asks dom0 for a GUI setting." → adapted. The order is taken, and the example stays: "When an HVM qube starts, its audio qube, such as `sys-audio`, no longer asks dom0 for a GUI setting." The fix applies to audio-only qubes, and `sys-audio` from the formula is the setup where users saw the notification.
2. Advisory 02, "All but `#1010` were open on 19 December 2026." → rejected. "All" would lose its noun; the sentence keeps the base's subject ("All items in this table").
3. Advisory 02, "if merged with `#1032`" → taken.
4. Advisory 12 status row, "A pull request merged on 19 December 2026 fixes one part." → taken.
5. Advisory 12, "on 19 December 2026, closing [qubes-issues#11402]" → rejected. A trailing participle adds a second action to the sentence; "and the merge closed" names who closed the issue.
6. Advisory 12, "If `tar` succeeds, restore still only logs volume import failures." → replaced by a sentence that answers reader point 5 below.
7. Advisory 12, "narrowed to extraction errors" → taken.
8. Advisory 33, "moved key loading into one Python program shared by the service and `split-ssh`" → taken.
9. Advisory 33, "The service logs the unreadable option file, skips that key and loads the others." → taken.
10. Coverage page, "without the failed volume import check" → rejected: a stack of four nouns (S10). "the check for a failed volume import" reads in order.
11. Proof page of #11401, "when it was narrowed to fixing qubes-issues#11402" → rejected. "It" could mean the fix, the sentence's subject (W7). The noun stays: "that pull request".

## Reader

5. What separates a failed data import process from a failed volume import? The merged code answers it, and the text now says it. The import of a qube's volume runs inside the import process but catches every error itself and only logs it (`_handle_volume_data()` in `qubesadmin/backup/restore.py` at merge commit `eef200f`: `except Exception as err` followed by `self.log.error`). So the process exits normally, and only a tar error, a forced cleanup or a process that really exits non-zero (as for the uncompressed dom0 home) gives exit 1. Advisory 12 now reads: "A restore now exits with an error if archive extraction or the data import process fails. But the import of a qube's volume catches its own errors, so when `tar` succeeds, a failed volume import is still only logged."

The coverage table's U8-04 row is part of the page "Uncovered-territory audits: results, 12 December 2026". Its first cell says it was "one commit added to our" #545, and its evidence cell describes "#545 plus the commit". So the row records the 12 December test. Its upstream cell gives the merged state and what the merge left out. Package availability and the status counts match NOTES.md (`release4.3` at v4.3.36; R4.3 repositories up to 4.3.36; the UPSTREAM-STATUS sections sum to 104, with 12, 4, 18, 14, 53 and 3 by state).

6. Sentences the reader would skim: the first three are existing text outside the update, kept as in round 1. The model line of advisory 33 is the page's model disclosure, which every page keeps.

7. These are tracker pages, so there is no testing section. The #545 rework record is linked from advisory 12.
