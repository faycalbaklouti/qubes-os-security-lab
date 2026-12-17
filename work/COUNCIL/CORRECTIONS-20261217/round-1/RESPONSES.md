# CORRECTIONS-20261217 round 1: responses (author: anthropic/claude-opus-5-5)

Result of the round: clean (the reader restated the lead). Every cut and every reader point is answered below. The final text differs from the cut text where a point says "rejected" or "changed", so round 2 runs on the final docs.patch.

## Cuts (critic: openai/gpt-6.3-astra)

1. "Unlike the patch above, it has no profile option." Changed: the cut's "it" could point at #15 or #16. The row now says "Unlike the patch above, that fix has no profile option."
2. "No upstream issue or pull request covers the other findings." Accepted.
3. DELETE ", and the upstream report describes it in words" (page 67 Fix row). Accepted: the Fix section and the Upstream row right below carry it.
4. Shorter prototype sentence in the page 67 Fix row. Rejected: "the driver" would read as the shipped driver, but the reason is the prototype's own storage driver. The clause is existing text that is accurate and not outdated.
5. Split of the first part of the reference change. Accepted.
6. "The scan found only bytes the test had written." Accepted, with the qualifier of the proof README restored: "In the ranges it checks, the scan found only bytes the test had written." Without it the sentence reads as a whole-image result, which the proof doesn't state.
7. "The report proposes keeping both sizes for the frontend's lifetime to prevent this. That version wasn't built." Accepted.
8. DELETE of the last sentence of the page 67 Fix section (why the prototype isn't proposed). Rejected: existing text, accurate and not outdated; the table row only summarises it, and this lane changes only outdated lines.
9. "The pull request is tagged `sec:low`, the Salt twin `sec:mid`." Accepted.
10. "Both patches passed their respective live runs and unit tests. The revised patch is [qubes-ansible#60][pr60]." Rejected: the reader quoted this cut sentence as one to skip (answer 6), and it hides which run proved the revised patch, the one result a reader would assume. The row keeps "The first patch passed the first run and its unit tests. The revised patch, submitted as [qubes-ansible#60][pr60], passed the second run and its unit tests."
11. "the restored qube's service" wording. Accepted.
12. Split into "With the revised patch, a new disposable ran the play. The restored qube's log got no new entry." Accepted.
13. "In the second, plain `qvm-ls` listed the restored qube. Its hidden status wasn't checked." Accepted.
14. DELETE "`disp-mgmt-target-140acf41` and ". Accepted: the remaining example, `disp-mgmt-work-4488c0b1`, is the one the proof README shows.
15. "On the dom0 path, the helper only sees the disposable the plugin just created, so the extra check guards nothing." Accepted.

## Reader (openai/gpt-6.3-astra)

- Answer 5a, "Why does the Ansible advisory retain MEDIUM when its PR is tagged sec:low?": changed. The Classification row no longer states a rank, only "Folder `02`" and the two tags. The file name keeps MEDIUM, because this lane doesn't rename files; the mismatch goes to SUMMARY.md as a follow-up for the documentation lanes.
- Answer 5b, "Does onion-grater#16 describe a proposed fix or one already merged?": changed. The row now says "Its fix is the open pull request [Whonix/onion-grater#16]".
- Answer 6, sentences to skip: the Salt test sentence on page 87 stays, because it carries the fact that a paranoid restore creates a hidden qube under that name. The two "Models used" lines stay: they are the model disclosure. The cut sentence "Both patches passed their respective live runs and unit tests." is gone (point 10).
- Answer 7: tracker pages have no Testing and verification fold; the proof links are in the pages.
