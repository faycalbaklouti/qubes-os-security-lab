# Responses, round 3 (patch), QubesOS/qubes-core-admin#997

Author: anthropic/claude-fable-5-2. Critics: openai/gpt-6.3-astra (ready), ai-gateway/gemini/gemini-4-neon and
anthropic/claude-opus-5-5 (ready after the non-blocking changes). `RESULT: clean`, no blocking point. All three
chose option B, which the patch implements.

The four policy lines are unchanged (blob 45b149a8, tree 0a3e698ab6af4112d8b9b214e3daf44ae83248a9). I reworded
two sentences of the commit body, so the commit is now e3e4525e63e356080076935cefb91430841bc36e on main a9419362.
`git diff --shortstat` against the base, before and after this round: `1 file changed, 4 insertions(+)`.
`style-check --kind commit-msg`: 0 failures, 0 warnings. The shape round (round 4) gets this commit.

## ai-gateway/gemini/gemini-4-neon, non-blocking

| Point | Answer |
|---|---|
| Commit body order and cohesion (T2, T3, W6, W7): the no-rule refusal comes last without a contrast connective, the first-match premise is not linked to its consequence, "the call" has no antecedent | Fixed. The body now reads: "qrexec already refuses a qubes.ConnectUDP call that matches no rule. But a higher-numbered policy file can grant it with a wildcard allow, because 90-default.policy has no deny rule to match first." The refusal comes first, "But" marks the contrast, "because" gives the cause, and "it" refers to the call named in the sentence before. The paragraph ends on the risk the commit removes. |
| The guest packages' build commit appears only in my round-2 answers, not in the run logs; scrub host, qube and policy file names in the folds | Accepted for the proof folder and FACTS.md. The run's setup.log records the installed guest packages and the sha256 of each RPM and of both installed binaries. The proof folder adds guest-packages.txt, which ties those digests to the build's source commit and to the published proof page of #703. In the published copies and the folds, the host name, the lab qube names, the lab policy file names and my build tag are replaced by role names, and the README lists every replacement. |

## anthropic/claude-opus-5-5, non-blocking

| Point | Answer |
|---|---|
| The commit message's claims match the logs | Nothing to change. |
| Sentences 3 and 4 read as a contradiction (T3), "the call" refers to nothing (W7), the first-match sentence explains a basic the file states itself (D1.5) | Fixed as above. I kept the critic's order and connective. I did not take its subject "a wildcard allow in a higher-numbered policy file", which has eight words (S2); the subject is "a higher-numbered policy file". The stand-alone first-match sentence is gone; the reason is now the clause "because 90-default.policy has no deny rule to match first". |
| Sentence 1 uses plain present for a service that is not merged yet (S4, T7): keep it and say so in the PR body, or name #703 in the sentence and drop `For:` | Kept, with the `For:` line. FACTS.md tells the prose step to say in the PR text that the rule only matters once #703 is installed. `For: <url>` is how this repository's commits point at a companion PR (guide, section 5). |
| `For:` and the bare issue line mix two maintainers' forms | Kept, as the critic says. The issue line stays bare: the policy alone does not close #11335. |
| session.txt says "rpm -V same as before: clean", but `rpm -V` prints `.M.......    /var/run/qubes` before and after | Accepted. The logs stay as captured; rpmV.before and rpmV.after hold the output. The proof README and FACTS.md say: "`rpm -V qubes-core-dom0` printed one line, a mode difference on /var/run/qubes, before the first swap and after the last". "Clean" is not used. |
| The logs contain the host name, lab qube names, my build tag, internal paths and the boot_id (D2.5, D6 row 8) | Accepted, see the Neon row. The raw logs stay in the lane dir. The proof folder gets copies with role names (`client`, `server`, `test-template`, `dom0` for the host), neutral policy file names and a neutral build tag, without the internal path, and its README lists the replacements. traces.md holds the fold-ready blocks made from those copies. |
| No unit test is added, as in marmarek's own policy-line commits | Kept. FACTS.md names the parser run and the live run for the verification sentence. |
| "200/200" and the TCP 5b step are numbers that decide nothing (W8) | Accepted: FACTS.md places them in the folds and the proof folder, not in the visible text. |
| Trade-offs: no dom0 deny and no claim of one; keep the PR open as a companion and recheck #703 before pushing; say in one clause that 4.3 needs the cherry-pick only if #703 goes to 4.3 | All three are in FACTS.md (limits) and in push.md (the recheck of #703's service name and argument). |

## openai/gpt-6.3-astra, non-blocking

| Point | Answer |
|---|---|
| Keep the single `@anyvm @anyvm deny`; no dom0 line | Kept. |
| Keep the short warning, the aligned columns and the `+53` example | Kept. |
| Leave Makefile, spec and the service alone; keep the `For:` line; recheck the service name and argument before pushing | Kept; the recheck is in push.md. |
| The earlier blocker is resolved; keep the parser and live traces in the proof instead of adding a test that repeats the policy text | Kept. |
| Describe the build as the 4.3.53 backport with the identical policy file; record the changed man page and the 250 compiled files; describe `rpm -V` as unchanged across swaps; the live run says nothing about dom0 | Accepted, in the proof README and FACTS.md, in those terms. |
| No D0 rewrite needed | Two other critics asked for the reorder, and it reads better, so I made it. The claims are the same: what the service allows, the refusal without a rule, and the grant through a later wildcard. |
| Keep one commit, the companion link and the bare issue line last | Kept. |
