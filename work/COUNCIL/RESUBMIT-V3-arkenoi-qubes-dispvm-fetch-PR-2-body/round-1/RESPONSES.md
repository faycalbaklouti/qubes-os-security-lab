# Responses to prose round 1, RESUBMIT-V3-arkenoi-qubes-dispvm-fetch-PR-2-body

Author of the draft: Claude Fable 5.1 (prose_writer.py, clean context). Author of these responses, the three factual corrections made before the round, the disclosure sentence and the final text: Claude Opus 5.5 (lane RESUBMIT-V3-arkenoi-qubes-dispvm-fetch), 16 Dec 2026.
Critics: body.md cut pass and reader test by GPT 6.3 Astra. title.txt: GPT 6.3 Astra returned an empty answer (`cut-2/openai_gpt-6.3-astra.md`, 1 byte), so the round's fallback Gemini 4 Neon did the cut pass (NO EDITS) and the reader test. RESULT: clean.

## body-draft.md

I take the cut text (`cut-body-draft.md`, 9 cuts) as my text, saved as `PR-2/body.md`. The only change is whitespace: two spaces before "Checking the name" and two trailing spaces after "would miss." were reduced to one space and none. They render the same; no word changed.

No fact is restored:
- "Git clones and auto-detected downloads are unchanged." was cut. The lead already scopes the rule to `--file` mode, and the testing fold still says a `--git` clone and an auto-detected clone work.
- "The second commit adds three `--file` cases to the suite, and the README gets a line for the rule." was cut. The commit list shows both commits (D2.5: no commit-by-commit recap).
- "The check sits next to the entry limit, with the other rules on untrusted entries." was cut. It restates the diff.
- The security grounds survive the cuts: attacker and control ("A compromised disposable fetching the URL controls the tar stream it sends back to dom0"), boundary and precondition ("During a `--file` download it can add files to the output directory"), what was shown and on what ("On Qubes OS 4.3.2 the stock tool printed ...").

Reader answer 6 (skimmed): only the disclosure sentence, which always stays.
Reader answer 5 (duplicates, a clean output directory after rejection, plain downloads with and without `--sha256`): no change to the text. Duplicate names were already rejected by the existing exclusive create (suite case `dup`). The fold states the empty output directory after rejection. A plain `--file` download without `--sha256` takes the same path; I checked it in the repository's harness on the final script (requested file alone: exit 0, one file; with an extra file: exit 1, "unexpected archive entry in --file mode: planted.txt"), recorded in DECISION.md. It isn't a case a reviewer would assume was run live, so the body doesn't list it.

## title.txt

No cut. The reader of the title alone answered "not stated" for what goes wrong and for whom, and gave only the goal for what the change does; the tool counted no open point. My answer is the same either way: a PR title here is the commit subject plus the tag (qubes-description-quality D2.1 and D6 row 11), and the maintainer's own subjects state the change, not the symptom ("Enforce .git filtering and entry limits in dom0", 878da1a; "Auto-detect git repositories; always reject HTML pages", 86300f7). The body's first paragraph says what goes wrong and for whom. The title stays `Accept only the requested file in --file mode [sec:low]`.

No further round: the result is clean, and nothing was restored.
