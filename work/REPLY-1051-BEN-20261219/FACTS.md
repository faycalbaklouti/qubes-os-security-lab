# Fact sheet: reply to ben-grande on QubesOS/qubes-core-admin#1051

The pull request: "Sort qubes by a key instead of comparisons [perf:low]". ben-grande approved it at 04:13 UTC today.

His comment, verbatim (it quotes our PR body's fold "Restart, R4.4 lab, 316 qubes", whose lead says "stock is main, sk this
branch, pr1046 and pr1046sk the same with #1046, sk2 a package of the final head", and its table):

> | arm | restarts | median (min-max) ms | dom0 load before a run |
> | stock | 50 | 2901 (2790-3293) | 0.52-0.81 |
> | sk | 50 | 2508 (2344-2772) | 0.39-1.00 |
> | pr1046 | 50 | 2414 (2322-2549) | 0.32-0.91 |
> | pr1046sk | 50 | 2295 (2182-2391) | 0.29-1.05 |
> | sk2 | 10 | 2478 (2460-2538) | 0.36-0.55 |

"pr1046sk is #1051 + #1046 / - stock: 2901 / - pr1046sk: 2295 / - diff: 2901 - 2295 = 606 / That is a decent speedup. /
So #1051 + #1046 / > sk2 a package of the final head: / Unsure what this means, what it includes."

What he needs: what the arm sk2 is and what it includes. He is right that pr1046sk is main with #1046 and this PR.

Facts (all on the proof page or checked in the packages):
- Each arm is a qubes-core-dom0 package built with the repository's spec and installed with rpm in the R4.4 test system.
- stock = main. sk = this PR's branch. pr1046 = main with #1046. pr1046sk = main with #1046 and this PR.
- The sk and pr1046sk packages were built before I removed one unused import from this PR (`import qubes.vm.adminvm` in
  qubes/vm/qubesvm.py; its only use went with `QubesVM.__lt__`).
- sk2 is a package of the final head: the code that is on the PR now, the version he approved. Its qubesd code differs from sk
  only by that removed import line (checked by extracting both packages).
- sk2 got 10 restarts (one round, not five like the other arms): median 2478 ms, 2460-2538. That is in line with sk
  (2508 ms, 2344-2772). It also passed the same behaviour checks as the other arms.
- Proof page section with this: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7c3e0fffdab8cf3d16a800cf906b8740be109658/proofs/QubesOS__qubes-core-admin__domains-sort-key/README.md#how-it-was-tested
  (the "Behaviour" paragraph says: "The package of the restart runs was built before one unused import was removed from the
  change. A package of the final head passed the same checks afterwards, with 10 restarts at 2478 ms (2460-2538).")

Constraints for the reply:
- Two or three short sentences. Answer first. Plain prose, no list, no heading.
- Don't thank, don't restate his numbers or his subtraction, don't comment on the openQA remark in his review.
- The last line is exactly the disclosure the lane gives you to append; leave it out of your text, the lane adds it.
