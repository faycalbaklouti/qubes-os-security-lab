1. This clarifies which links to `QubesOS/qubes-issues` the tracker’s automated check accepts. It explains which files the check skips and when an unused entry on the short list causes a failure.

2. The old instructions don’t tell tracker maintainers that removing the last link to a listed issue can fail the check.

3. The README now describes both failure conditions and makes the exemptions explicit. The patch changes no code.

4. Not stated.

5. I’d check whether `check_index.py` requires a reference to **each** issue on the short list or just **one** issue from that list. The new sentence admits both readings. I’d also confirm that references in exempt files don’t count toward that requirement.

6. I would have skipped these unchanged sentences:

   > To recheck that the patch groups apply in the correct order to **copied remote snapshots without changing source trees**, run `python3 verification/maintainer-triage/check_series.py --scratch /srv/qubes-lab/runs` on the AWS lab; it records full patch/source hashes and detects ordering conflicts, **not** compilation or functional correctness.

   > Patch 26's real-source regression is a separate, runnable example of a limited but honest before/after test.

7. No “Testing and verification” section is visible. For this documentation change, I’d check the existing implementation and unit tests directly.
