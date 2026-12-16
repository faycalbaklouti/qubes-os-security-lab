# FINDINGS-EXP-U57: the EXP-U57 re-check of #11369 in the tracker

`docs.patch` (against tracker `d35b70765`, sha256 `e635572ef7801de73401e51a8aa339cb9b9ed65d5aa4c23dc278d743373af748`) publishes the re-check of our side-channel numbers on QubesOS/qubes-issues#11369. It changes three files and no index page:

| File | Change |
|---|---|
| `proofs/QubesOS__qubes-issues__11369-xen-mitigations/README.md` | A note under the title with the four places where the re-check disagrees, a "Re-check of 15 December 2026" section after the Overview table with a verdict and evidence tier for each of the page's 14 claims, a one-line pointer at each of the five paragraphs the re-check disagrees with, and the re-check steps in the Models line. The page's own text and numbers are unchanged. |
| `advisories/02-outside-threat-model-worth-fixing/77-LOW-xen-r43-lazy-fpu-avx-activity-between-qubes.md` (new) | The one security finding, folder 02, LOW (`sec:low`): four grounds first, impact and limits, "Am I affected?", the `spec-ctrl=eager-fpu=1` workaround (R4.3 only), verify steps, fix state, untested scope. |
| `docs/audits/exp-u57-2026-12-15.md` (new) | What was audited (versions, commits), how, a table of all eight findings with verdict, kind and where each went, one section per finding, smaller corrections, checked and clean, not covered. |

The re-check proof folder was already in the tracker (`proofs/QubesOS__qubes-issues__11369-recheck/`, commit 16daf53b4), so no new proof folder was made; all three pages link it.

## Apply note: two pending changes to one page

The tracker fix of lane EXP-U57-11369-FABLE-A2 (`R/EXP-U57-11369-FABLE-A2/tracker-fix/tracker-fix.diff`, sha256 `400b57f5...`) is not applied yet. Its judge verdict (22:15Z) asked the orchestrator to apply it after the comment edit; tracker HEAD `d35b70765` (23:02Z) has no change to the first record's page since 7f9fa27d2. Its hunks for that page and this docs.patch change the same lines, so only one can go in. This docs.patch covers the page the way this brief asks (the re-check added with a verdict per claim, the first record's text and numbers kept). Its index-row hunk (`proofs/README.md`) is outside this lane's scope and still useful. Tested on copies of both files at `d35b70765` (`applytest.sh`, both orders give identical files):

1. `git apply docs.patch`
2. `git apply --include=proofs/README.md tracker-fix.diff` (the A2 index row only)

If the A2 fix went in first: `git apply -R --include=proofs/QubesOS__qubes-issues__11369-xen-mitigations/README.md tracker-fix.diff`, then `git apply docs.patch`.

The advisory takes number 77, the next free one in folder 02 at `d35b70765`. If another lane's patch takes 77 first, renumber the file; the audit notes (`[adv]`) are the only link to it.

## Findings

Verdicts are the verifier's (EXP-U57, Claude Opus 5.5, bare metal). Where it corrected the first record (EXP-11369-SIDECHAN, Gemini 4 Neon), the pages say so and the verifier's verdict stands.

| # | Finding | Verdict | Kind | Page | Source files (lab host `R/`) |
|---|---|---|---|---|---|
| 1 | Lazy FPU: a qube sees whether the qube before it on the same core used AVX, also with PKRU in XCR0 | confirmed on bare metal with lazy switching forced (64/64 at 20 bit/s in 4 runs, 60 and 62/64 at 200 bit/s, passive 20/20 x4; eager: 0 of 7,954,615,477 reads); R4.4 not affected (Xen 4.22.0 has no lazy mode) | `sec:low` | advisory 77-LOW; audit notes finding 1; first record rows 1-7 | `EXP-U57/findings.json` V-01, `proof-for-publish/.../results.json`, `tables.md`, `logs/{b1,b4,s0,b5}-xin-*`, `b5-xen-dmesg-fpu.txt`, `source-review.md`; `EXP-11369-SIDECHAN/proof/logs/{bare-metal-b,nested-nonfam6,nested-amd-fam25}` |
| 2 | Clock channel between cooperating qubes on separate cores, default HWP and `hdc=no` | confirmed (63-64/64 in 18 runs; first record's receiver 59-64/64 in 4) | `feat:mid` (part of #11369; cooperative covert channel, not a security issue under the Data leaks page) | audit notes 2-4; first record row 8 | V-02, `logs/*-dstock*`, `*-dstock2*`, `*-fstock*`, `*-dnoturbo*` |
| 3 | The HWP `performance` preset closes it | refuted (59-64/64 in 9 runs with a receiver that sleeps between short reads; 34/64 twice with the first record's receiver) | correction | audit notes 3; first record note, row 9, pointer in Item 4 | V-02, `logs/*-dperf*`, `*-fperf*`, `src/aligned.py`, `src/hwp_arms.sh` |
| 4 | A fixed `desired:35` closes it | holds for the payload: neither receiver decoded it (25-33/64 in 8 runs, 42/64 in 1; 28 and 29/64); one value tested | `feat:mid` | audit notes 4; first record row 10 | V-02, `logs/*-ddes35*`, `*-fdes35*` |
| 5 | Lock hardening costs 0.9-1.4% (hypercalls), 0.5% (qrexec), 1.2% (qube starts) | not separable from differences between two stock boots; 2.7-2.9% with four threads under `performance`, where a lazy-FPU boot was also 1.7-1.9% slower | correction | audit notes 5; first record rows 11-12, two pointers | V-03, `tables.md` cost table, `logs/*-cost-*`, `*-ovh-*` |
| 6 | Xen ignores leaf 0x1F, shown by a nested boot | confirmed by source (leaf 0xB only, 4.19.6 and 4.22.0); the nested listing and runqueue don't show it | correction | audit notes 6; first record row 13, pointer in Item 1 | V-04, `source-review.md` |
| 7 | Shared L3 is a lower bound for E-core clusters | not supported (never measured; P-core L3 says nothing about E-core L2) | correction | audit notes 7; first record row 14, pointer | `EXP-U57/SUMMARY.md` difference 4 |
| 8 | Our issue body names only `CR4.PKE=0` guests and lists `main 9b0525d` for the FPU item | incomplete, and `main` has no lazy mode | correction | audit notes 8 | `EXP-U57/issue-body-handoff.md` |

Smaller corrections on the audit page: the "HWP clock dips" explanation for slow stock lock runs is unverified and was dropped from the comment; the re-check's `hdc=no` boot ran without `loglvl=all`, so its log has no HDC line.

## Where things stand publicly

- Our comment 7690500383 on #11369 was corrected in place at 22:34:55Z (`JUDGE-QUEUE/done/EXP-U57-11369-FABLE-A2.md`).
- The reply to @ryrona2 (`items/EXP-U57-11369-FABLE-A2-reply.json`) is still in items/.
- The issue body is unchanged (snapshot 22:47:31Z); its rework facts are in `EXP-U57/issue-body-handoff.md`.
- No PR, mail or patch exists or is planned for these results.

## Duplicate check

`docs/submissions.md` at `d35b70765` lists only the issue for #11369. JUDGE-QUEUE: EXP-11369-proof-comment (done, 14 Dec), EXP-U57-comment-7690500383-edit (held, superseded), TIGHTEN-POSTS-20261214-r01-...-c7690500383 (held; its text keeps the refuted `performance` claim, so it must stay held), EXP-U57-11369-FABLE-A2 (done), EXP-U57-11369-FABLE-A2-reply (pending). No tracker page covered the advisory or the audit notes: the only earlier lazy-FPU text is the source-only report `audit/tcb/novel-microarchitectural-flaws-qubes-xen.md` (finding 04), which the advisory links and whose untested statements it marks. This lane queued nothing.

## Checks

- `render_md.py --check`: 0 errors, 0 warnings on all three pages (a 406-character table row in the advisory was shortened). Rendered desktop and phone, light and dark; looked at the advisory (desktop light), the audit notes (desktop dark) and the first record's page (phone light, top two tiles). The 3-column verdict table scrolls sideways on a phone, as the page's own Overview table does.
- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`: 0 failures, 0 warnings on all three pages (this SUMMARY.md is an internal note, so its lane IDs and model names are expected and it isn't checked) and on the first record's added lines alone (the base page is 0/0 too). Fixed on the way: one FAIL ("nested lab" on the audit page), long sentences (8), identifier density (4), one semicolon, a code name in the audit page's first sentence, the audit page's long Models line. No WARN is left to answer; the INFO notes left (S3 passives, S2 subjects, W7 pronouns) were re-read.
- Leak grep on the added lines (lab host, lane and qube names, IPv4 addresses): nothing, apart from the audit page's file name, which the brief gives, and a false hit on "flaws".
- Numbers: every figure re-derived from the re-check's `results.json` (36 FPU runs, 48 frequency runs) and `tables.md` (cost table, AVX share test), and from the first record's page. Xen 4.19.6 source lines checked in the lab host's audited tree (`spec_ctrl.c` 62-69, 964-973, 1028-1036; `i387.c` 218-240; `xstate.c` 975-981; `xstate.h` 125-135; `cpu/common.c` 660-668; `cpu-policy.h` 89; `hwp.c` 22; `credit2.c` 457, 850-1005).
- Freshness: the re-check ran on `xen-hypervisor-4.19.6-7.fc41`. qubes-vmm-xen `release4.3` is now at 4.19.6-9 (`60777e8`, 15 Dec); its new patches (XSA-537, XSA-538, XSA-552) touch `memory.c`, `p2m-pt.c`, `domain.c` (vcpu_op and time areas), `vcpu.h`, not the FPU, lock, HWP, topology or scheduler code. The pages say so and link the compare view. `main` is still `9b0525d`. The `git fetch` that showed this ran in the lab host's shared qubes-vmm-xen clone (updates its remote refs only).

## Council (`COUNCIL/FINDINGS-EXP-U57/`)

PLAN.md (options, choice, trade-offs) went in as context of every round, with the re-check README.

| Round | Input sha256 | Cut pass | Reader | Result | Responses |
|---|---|---|---|---|---|
| 1 | `4e6b9673...` | GPT 6.3 Astra, 14 cuts (13 taken, 1 rejected) | GPT 6.3 Astra, 0 gaps; 4 points fixed | clean | round-1/RESPONSES.md |
| 2 | `cdaf3655...` | GPT 6.3 Astra, 18 cuts (all rejected with reasons) | GPT 6.3 Astra, 0 gaps; 2 precision points fixed | clean | round-2/RESPONSES.md |
| 3 (last) | `e635572e...` | GPT 6.3 Astra, 30 cuts (all rejected with reasons) | GPT 6.3 Astra, 0 gaps; its 6 questions answered, none needs a change | clean | round-3/RESPONSES.md |

docs.patch is byte for byte the input of round 3, the last round (`cmp` with `round-3/inputs/docs.patch`). Rounds 2 and 3 were run because rounds 1 and 2 led to edits (13 cuts and 4 fixes, then 2 precision fixes); every critic point has an answer in the round's RESPONSES.md. Every round was clean on the reader test, so nothing is held.

## Model record

| Step | Model | Evidence |
|---|---|---|
| First measurements (EXP-11369-SIDECHAN, 14 Dec) | Gemini 4 Neon | EXP-U57 SUMMARY.md model record |
| Re-check measurements, source reading, analysis, re-check proof README (EXP-U57) | Claude Opus 5.5 | EXP-U57 SUMMARY.md (its transcript: all claude-opus-5-5) |
| Xen source check (EXP-U57-11369-FABLE) | Claude Fable 5.2 | EXP-U57-11369-FABLE-A2 SUMMARY.md |
| This lane: source reading, re-deriving the numbers, source-line checks, PLAN.md, the text of all three pages, fixes after the checks and council rounds, responses, SUMMARY.md | Claude Opus 5.5 | `out.jsonl`: all assistant messages are claude-opus-5-5, on two routes of the same model (anthropic until a gateway failure at 2026-12-15T23:07:31Z, then ai-gateway-anthropic until 2026-12-16T00:02:49Z, then anthropic again; message events per route: 306 on ai-gateway-anthropic, 208 on anthropic). The writer gate had moved the lane from Fable 5.2 to Opus 5.5 at start (`family.note`). No refusal fallback answered; no Gemini or GPT model wrote text. |
| Council critics (cut and reader passes) | GPT 6.3 Astra, rounds 1 to 3 | `COUNCIL/FINDINGS-EXP-U57/round-*/SUMMARY.md` |

The three pages' Models lines name these steps: "first measurements by Gemini 4 Neon, re-check and text by Claude Opus 5.5, a source check by Claude Fable 5.2, review by GPT 6.3 Astra".

## Follow-ups (not done here)

- Index pages for the documentation lanes: README.md, advisories/README.md, the folder 02 README and proofs/README.md (its 11369 row still says "EPP=0 closes", "lock-harden ~0.5-1.2% cost" and "100% LLC lower bound"; the A2 fix has a corrected row). WORKAROUNDS.md section 15 could list `spec-ctrl=eager-fpu=1` for R4.3 on CPUs that switch lazily.
- The #11369 issue body (finding 8), with the facts in `EXP-U57/issue-body-handoff.md`.
- Not measurable here: AMD hardware (lazy switching default, and its cost), Intel hybrid CPUs (E-core L2, leaf 0x1F), power use of the HWP settings, a non-cooperating clock observer.

## Hosts and cleanup

No VM, lab boot, lock, package swap or monitor was used. On the lab host: reads of the lane dirs, the tracker checkout, JUDGE-QUEUE, the GitHub snapshot and the audited Xen 4.19.6 tree, the `git fetch` above, and the writes into `R/FINDINGS-EXP-U57/` and `R/COUNCIL/FINDINGS-EXP-U57/`. On aws2 (boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636): the tracker clone, the source copies and the renders are deleted at the end; the lane's own files stay.
