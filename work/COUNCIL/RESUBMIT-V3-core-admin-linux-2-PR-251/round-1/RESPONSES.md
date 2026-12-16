# Responses, RESUBMIT-V3-core-admin-linux-2-PR-251 round 1 (plan)

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra, 4 blocking points, choice A revised. `git diff --shortstat a2ff2c3` before and after this round: 1 file changed, 4 insertions(+), 1 deletion(-), unchanged (the tree stays 5ba87bf2).

## Blocking

1. The literal value `rd.qubes.hide_pci=rd.qubes.hide_pci` stops the boot on stock and is ignored with the change; check whether dracut can tell it from a bare option, else make it an explicit, disclosed decision. Checked in the new harness run (PR-251/harness2/harness.log, dracut 103-4.fc41): `getargs` prints `rd.qubes.hide_pci` both for a bare option and for that literal value (`getargs rc=0 [rd.qubes.hide_pci]` in both rows), so dracut's helper can't tell them apart. `getarg` can, but only for the last occurrence. Telling them apart would mean parsing the command line in the hook instead of using dracut's helper, which the repository prefers ([#85](https://github.com/QubesOS/qubes-core-admin-linux/pull/85)) and the critic's own non-blocking point keeps. So it is an explicit decision, now stated in the commit message ("An occurrence without a value is still ignored, and so is the value "rd.qubes.hide_pci", which getargs prints for such an occurrence too.") and in FACTS.md as a visible fact. The cost: a value nobody writes on purpose is ignored instead of stopping the boot. The alternative without the filter would stop the boot on every bare `rd.qubes.hide_pci`, which stock ignores.
2. "An invalid value in an earlier occurrence now stops the boot" exceeds the evidence: `zz` was tested last, and `die` was replaced by a print. Accepted. The new run adds `rd.qubes.hide_pci=zz rd.qubes.hide_pci=00:1f.3`: stock and reverted give `HIDE_PCI=[00:1f.3]` (the invalid value is ignored), the change gives `WARN DIE`. The texts now say what the run shows, that values of earlier occurrences go through the same checks and an invalid one is no longer ignored, and they don't call the harness a boot. The harness replaces `warn` and `die` with prints (proof README says so).
3. One fold for summary and traces; regression evidence missing. Accepted: the body gets the bold Testing and verification fold first (where it ran, before and after, the devices left alone, the harness scope, what wasn't tested, the proof link), then plain folds with the decisive lines of the before, after and harness runs; the full logs stay on the proof pages.
4. The attribution of the evidence to trees. Accepted and recorded with full IDs. The 12 Dec boot used RPMs built from f2ca1b27a3ac0fc81cef2266375e9ea35d37e54f, tree 5ba87bf29a6b247b952da9ad8ce27f3449c25af9. The 15 Dec harness used 32b4331d3cd335009c380bfabf2c35f0bd880c4b, tree 5ba87bf2 (same). This lane's commit has the same tree 5ba87bf2 (`git rev-parse HEAD^{tree}`), and the new harness ran on this lane's tree itself (hook sha256 f19ca0b302f455ac in the log; stock and reverted 8d9edf9fad555e28). The boot result carries over because the code is byte-identical; DECISION.md and the proof README name all three commits.

## Non-blocking

- Keep the change in the one reader with getargs and the existing checks; no `tr`. Agreed (option A).
- Leave `rd.qubes.dom0_usb` alone. Agreed (option C rejected).
- One amended commit, no trailer, `dracut:` subject, `Fixes` line; keep the base if the upstream comparison holds. Agreed: main is 3cddca7 today and `git diff --stat a2ff2c3 origin/main -- dracut/` is empty, so no rebase.
- No unit-test commit; the harness is a parser check, not a boot or UKI test. Agreed; the proof README says so.
- Lead with the symptom in plain words. Accepted for FACTS.md (sentence 1 without code names).
- Keep `[bug:mid]`, `Fixes` below the folds, the disclosure last, unknown attribution marked unknown. Agreed; the finding is `unknown` in the models record, as the attribution file says.

Choice: A, with the commit message stating both behaviours. Recorded at the end of PLAN.md.
