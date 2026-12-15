# Round 6 (prose, draft) responses

Author: Claude Opus 5.5 (ai-gateway-anthropic route). Critics: openai/gpt-6.3-astra (3 blocking), gemini/gemini-4-neon (6 blocking); gemini/gemini-4-carbon timed out after 900 s and counts as not done. The draft had the folds and the proof link as placeholders; the final text goes to round 7 with every result checked against the logs.

## openai/gpt-6.3-astra

- B1, the opening overstates which callers grant access: accepted. Sentence 1 now reads "The proxy strategy in dom0 uses any existing qube ...", and the grounds say that from a management qube the policy helper grants the rules only to qubes created by that management qube, which a restored qube isn't (`check_tag()` in `qubes-rpc/qubes-ansible-manage-policies`; the restored qube is tagged `created-by-disp-backup-restore`, logs/setup.log). GPT's "When run from dom0, ..." wording was not used because it fronts a clause in sentence 1 (S1).
- B2, what makes the fix safe on a name collision: accepted. "If a qube with that name exists anyway, qubesd refuses to create the disposable and the play fails for that host." The naming rule stays, with the hyphen: maintainers see the name in the banner and in `qvm-ls`.
- B3, the cleanup claim and why it belongs here: accepted. "Every run now creates a disposable. If adding the qrexec rules failed, each run would leave one more running. So after the disposable starts, the proxy undoes each completed setup step in reverse order, even when a later step fails."
- NB title and tag: kept. NB precondition wording: rewritten as "This needs qubes-ansible, an optional package, installed in dom0, where the proxy becomes the default strategy." NB impact wording: "can then run commands as root in `<target>`, an existing qube outside the backup, when dom0 next runs a play for that target." NB terminology: "management disposable" in the prose, `DispVM` only in the title, which is the commit subject. NB repetition: the second statement of the cause is gone; the exact name format stays, now with the hyphen. NB secondary effects: the shared-prefix case stays in the proof only. NB table: columns now read "the play started the restored qube" and "the restored qube wrote a file as root in `work`"; "this branch reverted" became "the fix reverted". NB verification paragraph: the tests are stated plainly, with numbers ("The other 16 tests in `tests/qubes/test_proxy.py` pass with main and with the fix."). NB start limitation: kept with versions (Neon asked for the repository), one sentence. NB length: the repeated cause and the repeated naming arithmetic are gone; see Neon NB1. NB trailers: kept; the model line comes from SUMMARY.md and the transcripts.

## gemini/gemini-4-neon

- B1, opening and the management-qube limit: accepted (as GPT B1).
- B2, fail-closed on collision and the hyphen: accepted (as GPT B2).
- B3, why the cleanup change is in this PR: accepted (as GPT B3).
- B4, the qubesd sentence is orphaned: accepted. It now closes the cleanup paragraph, the place where start failures belong, and names current-testing.
- B5, "the same results" is opaque, and the built packages aren't distinguished from 1.4.3: accepted. "1.4.3 as shipped" in the grounds and the table; "I built the other packages from their commits with the spec in `rpm_spec/`" (no possessive); the suite result is a number. The CLI tests and black stay in the fold.
- B6, `Related to` versus `Fixes`: kept non-closing, with the reason in the line itself: "Related to QubesOS/qubes-issues#11412 (the same bug in qubesctl)". That issue closes with QubesOS/qubes-mgmt-salt#50; this PR changes another component.
- NB length and table introduction: one sentence now introduces the scenario before the table, and the tested builds are listed once in the table. The text is still much longer than this repository's median, because a `sec` item needs its four grounds and D2.3 asks for the name change, the untested caller and the limitation; nothing else is visible.
- NB paranoid-mode as a worst case: accepted, "a restore keeps those names, also with `qvm-backup-restore --paranoid-mode`".
- NB pronouns: "That qube gets ..." replaces "It gives that qube ... sends it ...", and "I showed the root access ..." replaces "I showed it ...".
- NB interrupted coordination and "dom0's": rewritten, no possessive.
- NB and-chaining and tense: the test results are separate sentences in the present tense for the tests' behaviour; the run itself is past ("gave").
- NB terminology: as GPT NB.
- NB model line: shortened ("patch and tests"); it stays one line because the executors and the checker look for one line starting `Models used:`. The S6 warning on it stays.
- NB proof label: "Logs and scripts: PROOF_URL"; the packages are not in the proof folder (their hashes and the build script are).
