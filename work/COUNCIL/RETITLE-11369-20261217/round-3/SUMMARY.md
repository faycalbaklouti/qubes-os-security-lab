# Council RETITLE-11369-20261217, round 3 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut TITLES.md: openai/gpt-6.3-astra | 3 cuts applied, 0 not found | - | - | 28 s |
| reader TITLES.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |
| cut PLAN.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 38 s |
| reader PLAN.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 40 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## TITLES.md

Cut text: `/srv/lanes/council/RETITLE-11369-20261217/round-3/cut-TITLES.md` (3 cuts applied, 0 not found in the text).

### Cuts

- DELETE "body and labels unchanged; "
- DELETE "turned out to "
- REPLACE "and the one left (eager FPU on R4.3)" WITH "and the fourth (eager FPU on R4.3)"

### Reader

1. Issue #11369 asks whether Xen’s default microarchitectural mitigations suit modern x86_64 CPUs. The proposed edit lowers its priority from medium to low.

2. No user-visible failure or affected user is stated. Eager FPU on R4.3 is the only default still under consideration.

3. It changes the title suffix from `[feat:mid]` to `[feat:low]`. The rest of the title stays the same.

4. Measurements indicate that three defaults need no change. The fourth has a one-option workaround and no user report. Maintainers use the suffix to assign labels.

5. I’d check that the measurements support leaving the three defaults alone and that the workaround covers the remaining R4.3 case.

6. None.

7. No. There’s no testing section in the supplied text. I’d look at the measurements in the issue before accepting the lower priority.

## PLAN.md

Cut text: `/srv/lanes/council/RETITLE-11369-20261217/round-3/cut-PLAN.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The Feature request template supplied `P: default`, so that label isn't a maintainer's view of urgency." WITH "The template supplied `P: default`, not a maintainer."
- REPLACE "The observer in the test was passive: an unprivileged qube on the same core told AVX2 and SHA-512 bursts in another qube apart from idle" WITH "A passive, unprivileged qube on the same core distinguished another qube's AVX2 and SHA-512 bursts from idle"
- REPLACE "`[feat:low]`, suffix only; title words, body and labels stay." WITH "`[feat:low]`, suffix only."
- REPLACE "Trade-off: the suffix overstates a request whose remaining part is one R4.3-only hardening default, and it was set before the evidence." WITH "Trade-off: the suffix predates the evidence and overstates the one remaining R4.3 hardening request."
- DELETE "The passive observer learned only that another qube on the core used vector registers."
- REPLACE "Upstream treated the same signal as a performance and complexity question: XSA-267 kept lazy FPU on AMD and Atom on purpose, and Xen 4.22 and Linux v4.10 removed lazy FPU without an XSA or CVE." WITH "Xen 4.22 and Linux v4.10 removed lazy FPU for performance and complexity, without an XSA or CVE."
- DELETE "Ben and marmarek use the suffix to label our items (tracker docs/title-suffix.md)."
- REPLACE "A title edit with no comment is the lowest-noise way to correct the suffix." WITH "A title-only edit avoids an extra comment."
- REPLACE "Option 1: change the title suffix from `[feat:mid]` to `[feat:low]`." WITH "Option 1: change the suffix to `[feat:low]`."

### Reader

1. This proposes lowering the priority of Qubes issue #11369 from `[feat:mid]` to `[feat:low]`. Of the four Xen defaults originally questioned, only eager FPU switching on some R4.3 systems remains under consideration.

2. Maintainers who label issues in bulk from title suffixes may give this request more priority than the new evidence warrants. No user has reported a problem.

3. Change the title suffix to `[feat:low]`. Leave the issue body and maintainer-assigned labels intact, without posting a comment.

4. The remaining request affects a limited set of systems, has a workaround, and doesn't apply to R4.4. The author considers the observed cross-qube activity signal insufficient to classify the request as a security issue.

5. Does observing another qube’s computational activity without its cooperation constitute a confidentiality breach under the Qubes threat model, even without recovering register contents? I’d also check whether the executor actually omits the body from the PATCH. The plan says both that it does and that it doesn't.

6. I skimmed these sentences:

   > The `[feat:mid]` suffix dates from 12 Dec, before the 15-17 Dec re-check and measurements; the priority judge (PRIORITY-qubes-issues-11369-tag-20261217/VERDICT.md, Gemini 4 Neon, 17 Dec) now rates it `[feat:low]`.

   > Xen 4.22 and Linux v4.10 removed lazy FPU for performance and complexity, without an XSA or CVE.

   > No maintainer requested `mid`.

   > Maintainers decide the labels.

7. No. There’s no “Testing and verification” section in the rendered plan. I would open the measurement evidence to assess the security classification before accepting the proposed suffix.
