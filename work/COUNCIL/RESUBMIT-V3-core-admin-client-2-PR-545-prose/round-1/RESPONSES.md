# Responses, prose round 1, PR 545 (RESULT: clean)

Body: all 10 cuts taken. PR-545/body.md = cut-body-r1.md with trailing spaces and double spaces removed; no word changed, no fact restored.
Reader answer 6 quoted "An archive counts as failed if tar or the data import process exits non-zero, or if tar is forcibly terminated (only after a failure)." Kept: it is the behaviour change (a failed import process now counts, which matters for dom0's home). The disclosure always stays.
Reader answer 7 (why #520 in the live test): the testing spoiler says the RPMs are 4.3.36 plus #520; the reason (main's restore behaviour; the fix needs #520) is on the proof page. No change.
Title: the cut "exit nonzero" is not taken. The PR title is the fix commit's subject plus the tag (description skill D2.1), and that subject went through patch rounds 2 and 3 as "backup/restore: exit with an error when extraction fails". Title stays "backup/restore: exit with an error when extraction fails [bug:low]".
