# Council FINDINGS-UPSTREAM-STATUS-20261217-DELTA, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut delta3.patch: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 28 s |
| reader delta3.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## delta3.patch

Cut text: `/srv/lanes/council/FINDINGS-UPSTREAM-STATUS-20261217-DELTA/round-3/cut-delta3.patch` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "For links to `QubesOS/qubes-issues`, the check accepts the issues the audit opened, which it reads from the generated [submissions page](../../docs/submissions.md), and a short list of issues opened by other people." WITH "For `QubesOS/qubes-issues`, the check accepts the audit's issues from the generated [submissions page](../../docs/submissions.md) and a short list of issues others opened."
- REPLACE "The check ignores such links in proofs, audit notes and advisories, which may cite any related upstream issue." WITH "Proofs, audit notes and advisories are exempt and may cite any related upstream issue."
- REPLACE "The issue-link scan also skips the ops, skills and work folders, which mirror the audit's tools and working data." WITH "The issue-link scan also skips the mirrored `ops/`, `skills/` and `work/` folders."
- REPLACE "In the other pages and logs, the check fails on a link to any other issue of that tracker, and on an issue of the short list that none of them links any more." WITH "The check fails if a scanned page or log links to any other issue in that tracker or if no scanned page or log links to an issue on the short list."

### Reader

1. This clarifies which links to `QubesOS/qubes-issues` the tracker’s automated check accepts. It explains which files the check skips and when an unused entry on the short list causes a failure.

2. The old instructions don’t tell tracker maintainers that removing the last link to a listed issue can fail the check.

3. The README now describes both failure conditions and makes the exemptions explicit. The patch changes no code.

4. Not stated.

5. I’d check whether `check_index.py` requires a reference to **each** issue on the short list or just **one** issue from that list. The new sentence admits both readings. I’d also confirm that references in exempt files don’t count toward that requirement.

6. I would have skipped these unchanged sentences:

   > To recheck that the patch groups apply in the correct order to **copied remote snapshots without changing source trees**, run `python3 verification/maintainer-triage/check_series.py --scratch /srv/qubes-lab/runs` on the AWS lab; it records full patch/source hashes and detects ordering conflicts, **not** compilation or functional correctness.

   > Patch 26's real-source regression is a separate, runnable example of a limited but honest before/after test.

7. No “Testing and verification” section is visible. For this documentation change, I’d check the existing implementation and unit tests directly.
