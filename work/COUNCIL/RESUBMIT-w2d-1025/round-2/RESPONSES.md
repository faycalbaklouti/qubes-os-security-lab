# Responses, round 2 (patch), QubesOS/qubes-core-admin#1025

Author: Claude Fable 5.2. Result of the round: 3 valid critiques, 1 blocking point (GPT), which I reject with the
evidence below. Every other point is accepted. The code is unchanged; the commit message is rewritten, and the
commit is rebased onto current `main` (`a9419362`, four commits after `54618967`, none touching these files).
New head `1f1c867b`, tree `cc3aa2ee20ea74cb7f4bb8a958e29871df1dbf58`; `git diff` of the commit against its
parent is byte for byte the one this round reviewed.

## openai/gpt-6.3-astra

| Point | Answer |
|---|---|
| B1 the same guard in `qubes/ext/admin.py` and `qubes/ext/gui.py`; put the lookup in one function in `qubes/ext/utils.py` | Rejected (outcome d would be wrong here, so the reason is spelled out). `evidence-inline-guards.txt` lists what the repository does. (1) The lookup is written in both handlers on `main` already: 2 places on base, 2 on head. The two extensions are independent modules; neither imports the other, and neither imports `qubes.ext.utils`. (2) `qubes/ext/utils.py` holds six device functions and is imported by `qubes/ext/block.py` only; a creator lookup there would be a new kind of content for that module and a new import in two files. (3) On `main`, six lookups of a qube by name are guarded inline with `except KeyError`, in five files, and no helper wraps such a lookup; `VMCollection` has no `get()`. (4) marmarek wrote that guard twice, inline, 16 lines apart in one function, in `6dbce825`. (5) The helper is not smaller: about seven lines plus two imports replace eight, and both handlers change shape. C3.2 asks for no new machinery unless a maintainer asked for it; nobody did. The duplication C3.7 names from #999 was logic (an expiry filter written six times); this is the repository's own four-line idiom at two call sites that already existed. Recorded count: `except KeyError` around the creator lookup, 0 places on base, 2 on head, for the reason above. Opus and Neon reached the same conclusion in this round. |
| N1 keep the fix in the extensions | Kept. |
| N2 `created_guivm` lookup outside the handler, no membership check | Kept as it is. |
| N3 both tests, existing fixture | Kept. |
| N4 the non-dom0 refusal was not exercised live; Keep 1 adds the tag from dom0 | Accepted. DECISION.md now says: the refusal of `created-by-*` for callers other than dom0 is unit coverage (`test_000_tags_permission` in `qubes/tests/ext_admin.py`, untouched), and Keep 1 adds the creator tag from dom0 to a qube created by dom0. |
| N5 same tree for tested and reviewed commit; 4.3 needs a manual backport; rerun after a change | Accepted. After the rebase the checks ran again on `1f1c867b` and on `main` `a9419362` (`checks-pr1025-1f1c867b.log`, `checks-main-a9419362.log`, `unit-three-arms.log`). FACTS.md says 4.3 has the same two lookups and that the cherry-pick needs a small hand resolution. |
| N6 three `Fixes` lines, no co-author trailer | Kept. |
| N7, N8 commit body: ambiguous "one", the long second sentence, the late "copies the tags" sentence | Accepted. New body: the failure; why paranoid mode restore leaves such templates; the tag call; then "A new disposable copies its template's tags", the lookup, the `KeyError`, and what the commit does. No sentence names more than two identifiers. |
| N9 S11 on `--paranoid-mode` | Recorded in the lane note as a false positive: the two hyphens belong to the option. |

## anthropic/claude-opus-5-5

| Point | Answer |
|---|---|
| N1 first sentence | Accepted, with the proposed wording. |
| N2 "A disposable copies the tags of its template" | Accepted: it now opens the second paragraph, before the lookup. |
| N3 three identifiers in one sentence | Accepted: the two feature names are gone from the body ("to apply its features"); the lookup and the `KeyError` are separate sentences. |
| N4 style-check WARNs | Recorded in the lane note (S11 false positive; S3 passives have the topic as subject). |
| N5 commit and tree in the push note; the live run used the 4.3.53 backport | Accepted. push.md and FACTS.md name head `1f1c867b`, tree `cc3aa2ee`, and say the live run used `qubes-core-dom0` 4.3.53 rebuilt from `backport-on-v4.3.53.diff` (source tree `ce77fb52`). The changed lines of the two extension files are identical in that backport and in the commit (checked with `diff` of the two patches). |
| N6 one sentence on 4.3 in the PR body, no release4.3 PR | In FACTS.md for the prose step. |
| N7 PR title | In FACTS.md and push.md: "Tolerate created-by-* tags naming removed qubes [bug:mid]", and no sentence about the dropped commit. |
| N8 CI output for the tree | Accepted: the logs named under GPT N5 are inputs of round 3. |

## ai-gateway/gemini/gemini-4-neon

| Point | Answer |
|---|---|
| N1, N2 commit body paragraph 2 | Accepted, see GPT N7 and Opus N3. |
| N3 style-check note | Recorded, see Opus N4. |
| N4 CI logs; must-keep item 4 is unit coverage | Accepted, see GPT N4 and N5. |

## Size

`git diff --shortstat`: before this round (`54618967..3d54b392`) 3 files, +32 -2. After (`a9419362..1f1c867b`)
3 files, +32 -2. The PR today (`d6f47cb4..bc55cf91`): 6 files, +62 -3.
