1. The audit covers 16 commits that reached four Qubes OS repositories between 12 and 14 December 2026. It reports two reliability bugs confirmed on live systems, no demonstrated security impact, and two conflicts with existing pull requests.

2. On the unreleased 4.4 branch, a guest reboot could leave a qube unable to start again. Upstream fixed that failure, but memory reservation and a property reset event remain incorrect. Separately, a misbehaving qube can leave its own dom0 helper stuck after shutdown. The latter problem remains upstream.

3. This change adds an audit report and three proof pages documenting the findings, test results, upstream fixes, remaining problems and verification limits. It doesn't change the affected software.

4. Comparing the original package, a patched package and the original package again helps establish whether the test patch accounts for the observed difference. Keeping the findings in the tracker avoids duplicating an existing maintainer report or opening another issue without a user report.

5. Before merging, I'd ask:

   - Why does the results table say “Fourteen other commits” when several commits contributed to the two findings?
   - Why does “Checked and found clean” include commits with confirmed bugs? Does “clean” mean no security impact?
   - Can the opening distinguish the affected development packages from the Qubes OS 4.3.2 system used to test them? Otherwise, the later statement that 4.3 is unaffected sounds contradictory.
   - Does the evidence support the categorical statement that neither bug has security impact, or only that none was demonstrated?
   - Do all the proof links, logs and referenced files resolve?

6. I skimmed or would have skipped these sentences:

   - “Where the two passes disagree, the verification pass takes precedence.”
   - “The raw lists and the checks below are in the proof folder [QubesOS__qubes-core-admin__upstream-delta-2026-12-14][checks].”
   - “The staging branch of qubes-desktop-linux-menu holds one commit, `3ecbd21f`, that is not on its main branch yet.”
   - “We have no open PR there.”
   - “They make no timing or memory claim.”
   - “The first line of each log names them.”
   - “Some merges pass more tests than their heads because they include the new upstream tests.”
   - “The only edits to the logs and scripts were qube names by role and `/root/repro` for the scratch directory.”

7. Yes. I'd want to check which packages were actually installed, which failures returned after reverting the test patches, and what remained untested. There is no collapsed “Testing and verification” section in the supplied text, though. The verification material is already visible, and only the model disclosures are collapsed.
