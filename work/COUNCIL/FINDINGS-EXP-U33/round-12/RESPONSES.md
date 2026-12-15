# FINDINGS-EXP-U33, round 12: responses

Written on 15 December 2026, about 16:35 UTC, by anthropic/claude-opus-5-5 (writer gate: Fable 5.2 and Fable 5.1 did not answer).

Round 12 reviewed the exact text that `docs.patch` ships: `sha256sum` of `inputs/docs-pages-r12.patch` and `inputs/docs-r12.patch` equals that of `git diff` in the tracker clone. The round ended clean: three valid critiques, no blocking points, and "ready" from all three. The text was not changed after the round, so no point below led to an edit. The wording points go to the documentation lane as follow-ups, listed in SUMMARY.md.

The first start of round 12 at 15:57 UTC was stopped before any critic answered, because its `facts-r12.txt` held only a shell error. The folder was removed, the file was rebuilt from a script, and the round was started again at 16:15 UTC with the same artifacts.

## A. GPT 6.3 Astra (actual: gpt-6.3-astra)

| # | Point | Outcome |
|---|---|---|
| A1 | Audit page, U33-F08b paragraph: "ran as SYSTEM only when the helper itself ran in a qube, and from dom0 with the signed-in user's limited token" joins two uneven cases. Neon (B2) and Carbon (C1) raised the same sentence. | Not applied in this publication. Each case is stated once, the sentence attributes both to the commit, and no critic found a factual error. Passed to the documentation lane: "The commit says that until then the command in Windows ran as SYSTEM when the helper ran in a qube. When the helper ran in dom0, the command ran with the signed-in user's limited token." |
| A2 | Relay proof: "The `-PatchedRelayCs` option needs the prototype patch" leaves the expected input unclear. The script passes the value to the C# compiler. | Not applied in this publication. The sentence is true, because the option needs the relay source with the prototype patch applied, and the folder includes neither. Passed to the documentation lane: "The `-PatchedRelayCs` option takes the path of a relay source with the prototype patch applied, and this folder doesn't include one." |
| A3 | Audit page: keep the final-review link, the paragraph split, the dated revisions and the split between the helper and the command in Windows. | Kept. |
| A4 | Advisory and proof pages: keep the distinction between released versions, source reading, test builds and proposed fixes, and don't link the copies in `work/`. | Kept. |
| A5 | Keep the checks and the workaround ahead of the details, the proof pages, the log excerpts and the stated limits. | Kept. |
| CHOICE | One `sec:mid` advisory in folder `02`, nine `bug:low`, U33-F06 refuted, prototypes not recommended. | Agreed. |

## B. Gemini 4 Neon (actual: gemini/gemini-4-neon)

| # | Point | Outcome |
|---|---|---|
| B1 | The audit page's findings table and the relay proof still call the staging folder "proposed", while the audit page now says the prototype fixes "aren't proposed". | Not applied in this publication. Both pages say the folder belongs to a prototype and that it wasn't run as a fix, and the critic found no factual error. Passed to the documentation lane: "the staging folder of the prototype fix" in both places. |
| B2 | The U33-F08b sentence that joins the two cases is uneven. | As A1. |
| B3 | "asks for SYSTEM for the command in Windows" repeats the preposition. | Not applied in this publication. Passed to the documentation lane: "asks for SYSTEM to run the command in Windows". |
| B4 | The harness proof says it doesn't include "the prototype patches to the real driver sources", but the folder also covers `libxenvchan` and the qrexec wrapper. | Not applied in this publication. The sentence is true for every patch it names, and it implies nothing about the other two components. Passed to the documentation lane: "the prototype patches to the real sources". |
| CHOICE | Publish as packaged, without links to the copies in `work/`. | Agreed. |

## C. Gemini 4 Carbon (actual: gemini/gemini-4-carbon)

| # | Point | Outcome |
|---|---|---|
| C1 | The U33-F08b sentence gaps its verb and names the calls rather than the command in Windows. | As A1. The documentation lane's wording names the command in Windows in both sentences. |
| C2 | Advisory, Fix: "The prototype isn't proposed as a fix, because its storage driver ..." gives the patch a storage driver. | Not applied in this publication. Passed to the documentation lane: "The prototype patch isn't proposed as a fix, because it also makes the storage driver turn resource shortages into failed requests instead of returning them to Windows for a retry." |
| C3 | Keep the one-line `Models used:` trailer despite the S6 warning. | Kept. |
| C4 | The classification, folder placement and tracker-only handling agree with maintainers' norms. | Agreed. |
| C5 | The advisory's structure and bounded claims agree with maintainers' norms. | Agreed. |
| C6 | The prototype wording after the `work/` mirror and the evidence tiers agree with maintainers' norms. | Agreed. |
| CHOICE | n/a | n/a |

## D. Shipped artifact

`docs.patch` in the lane dir is `inputs/docs-r12.patch` byte for byte (sha256 `ab0731a0f4a974649755315bfbcedc4de59a4272227d724baa40d2c4b4cda61e`). The base moved to `5f068104`, which adds only lab working data under `work/`. Git then abbreviated blob IDs to nine characters, so the patch was written with `git diff --abbrev=8`, and the content is unchanged. On a worktree of `5f068104` with the patch applied, `check_index.py` (89 linked issues), `test_index.py` (10 passed) and `secret_scan.py` (28 paths) pass.
