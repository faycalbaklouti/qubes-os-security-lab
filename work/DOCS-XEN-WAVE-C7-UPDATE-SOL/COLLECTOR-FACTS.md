# December 22 Xen snapshot: count reconciliation

Inputs: `XENWAVE-COVERAGE-20261222T1735Z/coverage.json` and `coverage.md`
from the lab host. These are aggregate record checks, not new Xen tests.

| Check | Result |
| --- | --- |
| Collector problems | 0 |
| Source verdicts | 1,226 (517 code-note, 11 confirmed-source, 488 duplicate, 113 needs-lab, 97 refuted) |
| Needs-lab verdicts from a different family | 106 |
| Same-family variants kept because of lab records | 7 |
| Pending second source passes | 0 |
| Clean-row spot checks | 1,411 agree, 8 disagree, 1,419 sampled |
| Needs-lab outcomes | 55 reproduced, 3 not reproduced, 28 blocked, 27 pending |
| Other verdicts with lab outcomes | 3 reproduced, 2 blocked |
| Findings index | 69 entries: 55 + 3 reproductions and 11 source confirmations |

The 27 `needs-lab` entries with a null lab result all have a `lab_lane`.
There are 12 distinct values. The JSON does not name the model assigned
to those retries.

The old page's spot-check exclusion is stale. The corrected
`XV-015S/SPOTCHECK.tsv` records `clean` in both verdict columns for the
previously excluded row; the total rose by one agreement and one sampled
row, with disagreements unchanged. In `XV-R07/VERIFY.md` the courtesy
cross-reference is a note, while the JSON assigns the original lead to
its own verifier. The tracker mirrored both corrected inputs at the base
commit.

The companion notes and eight proof paths were verified at the specified
commits on the tracker mirror of `origin/main`. The pages distinguish
functional test results and their scope from a demonstrated security impact.
The upstream mail archive and duplicate disposition confirm that Stefano
Stabellini posted the MSI patch to xen-devel on December 15, 2026.
The patch does not cover HPET.

Input digests:

```
b107ec7017e7845509151d319798c3a60256e28c23c0665b77441d7c9309827f  coverage.json
aaac77932ea0e94231bc19ef070e85c1a961a9d267ece226ef74796eeec6c007  coverage.md
```
