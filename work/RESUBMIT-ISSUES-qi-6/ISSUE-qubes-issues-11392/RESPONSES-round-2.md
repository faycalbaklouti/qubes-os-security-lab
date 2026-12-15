# RESUBMIT-ISSUES-qi-6-11392, round 2 (prose): responses

Written by anthropic/claude-opus-5-5, 15 Dec 2026. Valid critiques: Gemini 4 Neon and GPT 6.3 Astra (Gemini 4 Carbon timed out).

## ai-gateway/gemini/gemini-4-neon

- B1, there is no `main` branch: accepted after checking the audited clone (`origin/HEAD -> origin/master`, 3da35c5 on `origin/master`, the repository guide names `master`). Release line: "R4.3 (qvm-create-windows-qube master 3da35c5)"; the fold summary says "master at 3da35c5". The proof README's "main" is a tracker error, noted in SUMMARY.md as a follow-up. The neutral qube name `res-main-tampered` stays as in the PR's own fold, so the two folds match.
- B2, steps fail without root: accepted, and replaced as GPT asked: step 1 says "As root in the clone", step 3 "In dom0, as root".
- B3, unmarked splicing in Actual: accepted. `[...]` marks every gap, and the `--- after: /usr/bin/qvm-create-windows-qube sha256 ..., first 3 lines:` header line is shown before the file contents.
- B4, Carbon credited: accepted; the line names GPT 6.3 Astra and Gemini 4 Neon, the two critics with completed reviews.
- NB dangling "marker tag ... as in the PR": accepted ("The file it installed in dom0 carries the added line. I renamed the marker tag in this excerpt, so the sha256 is that of the original file:").
- NB "This affects only ...": accepted ("Only users who install the tool with `install.sh` are affected.", right after the impact).
- NB step modifiers and bundled actions: accepted with the step rewrite below.
- NB hash provenance: accepted (see NB above).

## openai/gpt-6.3-astra

- B1, the steps changed the default template and set `safe.directory` for every repository, unlike the test: accepted. The steps now follow the recorded test: a clone of the default template, the copy and the `insteadOf` redirect in that clone, `install.sh` told to use the clone (the test used a wrapper answering `qubes-prefs default_template`), and the cleanup of the installed file, the resources qube and the clone. The paragraph above the steps names the two setup scripts in the test record; `safe.directory` is left to those scripts, which a reader runs only in the throwaway clone.
- B2, the invocation: accepted. Step 3 is the recorded command, `RESOURCES_QUBE=res-main-tampered bash install.sh test-net`, with the neutral names used in the fold.
- NB release, title, template: kept.
- NB security grounds: kept; the text says the installer "copied into dom0" a changed file, not that it ran.
- NB mechanism wording: accepted ("That signature covers the 2019 commit, not the file the installer copies into dom0").
- NB "This affects only": accepted.
- NB reproduction sentence: accepted ("I tested it on Qubes OS 4.3.2: the installer printed ..."); "tested" carries the checker's evidence slot.
- NB Expected: accepted ("`install.sh` refuses the unsigned commit, because the signature it asks the user to check should cover the code it copies into dom0.").
- NB renamed marker: accepted.
- NB fold summary: accepted ("Installation with master at 3da35c5 (qube names and the marker tag replaced by neutral ones; usage text left out)").
- NB scope and links: kept.
- NB attribution: accepted (see Neon B4).
- NB mechanical checks: noted.
