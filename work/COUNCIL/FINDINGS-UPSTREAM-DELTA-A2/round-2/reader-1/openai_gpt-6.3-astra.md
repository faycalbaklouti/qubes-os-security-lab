1. This documents an audit of 16 commits across four Qubes OS repositories between 12 and 14 December 2026. It reports two reliability bugs confirmed on a live system, explains which parts upstream has fixed, and records the effects on existing pull requests.

2. On the affected development version, a qube that rebooted could leave a dead Xen domain behind and become impossible to start again. Upstream fixed that failure, but two related bugs remain. Separately, a misbehaving qube can still leave its own dom0 helper stuck after destruction, requiring manual cleanup. Neither finding demonstrated a loss of isolation.

3. It adds an audit report and three supporting evidence pages. The test patches demonstrate possible fixes but aren't submitted as part of this documentation change.

4. Comparing the original packages, patched packages and original packages again helps establish whether the changes explain the observed results. Keeping the evidence on separate pages lets readers check individual findings without reading every log.

5. I'd check four points before merging:
   - The audit says the affected tests failed for 16 PRs, but the supporting page says only five PRs had failures. Which is correct?
   - The reboot proof describes five tests as “one per slip plus the two reboot scenarios.” Four slips plus two scenarios suggests six tests.
   - “Neither crosses a qube boundary” is confusing when one finding affects a dom0 process. I'd distinguish the observed effect from the absence of an isolation breach.
   - The hardening section says “Code review only, without live tests.” Its last row includes live measurements. Which observations does that qualification cover?

6. I would have skipped these sentences:

   > Where the passes disagree, the verification pass wins.

   > The "name protection" in the subject is the leading underscore of a Python name.

   > The three unit-only runs gave fail, pass, fail.

   > These files back the general checks of the [audit notes](../../docs/audits/upstream-delta-2026-12-14.md).

   > Both findings were tested live.

7. There is no “Testing and verification” fold in the supplied text. I'd open the two linked proof pages instead, particularly to check which package versions reproduced each failure and what remained untested.
