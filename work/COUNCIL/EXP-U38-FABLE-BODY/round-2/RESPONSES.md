# Responses to council round 2 (prose), EXP-U38-FABLE-BODY

Author of the round-2 text: anthropic/claude-fable-5-1. Author of these responses and of the round-3 text: anthropic/claude-opus-5-5, on which the resumed lane runs since 2026-12-15T10:26Z (the writer gate found Fable 5.2 and Fable 5.1 unavailable; the rule of 15 Dec allows Opus 5.5 then). The code is settled (tree `d9ac6b06`, bundle re-checked on 15 Dec: head `f0808070`, parent `55a87fe7` = upstream `main` today) and no point below touches it.

Outcomes: "Fixed" (the round-3 text does what the critic asked, with the new wording quoted), "Partly" (which part, and why not the rest), "Rejected" (the reason and its evidence). The round-3 text is `visible.md` (visible part), assembled with the folds and the trailer by `build_body.py` into `pr-body.md`.

## openai/gpt-6.3-astra

Blocking 1 (live folds without the commands that produced them; comparison without invocation; `rpm -q --qf ...` isn't the command that ran). Partly.
- Fixed for the live runs: the first live fold now says that `reproducers/live/install-standin.sh` put the test scripts into the UpdateVM and the backup qube in dom0, and that `reproducers/live/run-arm.sh arm1-stock` started the driver; its scenarios are the `=== scenario` lines, in that order. This is exact, not a reconstruction: `drive.py` logs `=== scenario <name>` once per command-line argument, in argument order (`for scenario in sys.argv[2:]: log("=== scenario", scenario)`, published `reproducers/live/drive.py`), and `run-arm.sh` (published, "run-arm.sh <arm name> <scenario>...") runs it from `/home/user` in the desktop session. The second and third live folds name `run-arm.sh arm2-patched` and `run-arm.sh arm3-stock-again`.
- Fixed for the unit and CI folds: each note names the published script that produced the logs (`reproducers/container/unit-arm.sh <tree>` in a Fedora 44 container; `reproducers/container/ci.sh` for the CI job commands), and each CI summary already shows the commands it ran.
- Rejected for the pixel comparison command and the `--qf` format string: neither is in any published file. The proof folder has no comparison script, and the swap log itself prints `+ rpm -q --qf ... qubes-manager`. Writing a command we can't show on the linked page would be a claim the page doesn't back (D6 check 9). Instead the notes say what can be checked: the comparison note says how each capture is compared (same name, other run, top 32 rows left out) and that every capture is under `screenshots/`, so anyone can repeat it; the swap note says the log shortens the `--qf` format string and that the next line is the query's output.

Blocking 2 (CI summary gives the patched result for both trees). Fixed. Fold summary: "CI job commands on Fedora 44 and Fedora 41: pylint 10.00/10, 422 tests passed on main and 430 with this commit, 1 skipped in both, screenshot test passes". Checked against the four summaries: pylint 10.00/10, 422 passed and 1 skipped on `main`, 430 passed and 1 skipped with the fix, `test_screenshots.py` 1 passed, on both Fedora releases.

Blocking 3 (backport conflict claim without public evidence). Fixed. The sentence is gone; the text says "That cherry-pick adds and removes the same lines as this commit.", which the proof README states ("the same added and removed lines").

Non-blocking, title and priority. Kept: the commit subject and `[sec:mid]`, no CVE, no QSB prediction, the code-execution limit.

Non-blocking, opening and preconditions. Fixed, except the backticks: "(sys-firewall by default)" stays plain, see the answer to Opus on backticks; "This happens when the user selects an available template in the Template Manager, or when the UpdateVM makes a template operation fail."; "A compromised qube that stores backups can do the same in the backup and restore tools, by making a backup to it or a restore from it fail." The suggested "you" became "the user", because the reader of a PR is a maintainer, not the user who selects a template (W10).

Non-blocking, cause and demonstrated effect. Fixed: the second paragraph now opens with the test system as a main clause, "I tested this on Qubes OS 4.3.2 in a virtual machine, with test scripts in the UpdateVM and the backup qube that sent text with `<img>` tags.", then "With the official `qubes-manager-4.3.25-1`, dom0 drew a test SVG image in the Template Manager and in the backup and restore error messages. It drew a test PDF image in a template description. Another SVG, from the Qt SVG tests, killed the Template Manager with a segmentation fault in the Qt GUI library. On its own, that crash is a denial of service." PDF stays limited to the template description.

Non-blocking, fix and visible side effects. Kept: the markup and whitespace sentences; helper, span, red line, copyright header and package lists stay in the commit.

Non-blocking, verification and coverage. Fixed in substance: "With the patched package, the three tools showed the text as sent, and the Template Manager kept running." and "The Template Manager changes have no unit test, because the CI job doesn't install `qui`. Only the live runs cover them." "Seven cases" isn't used, because the visible text never lists seven places; "the three tools" was introduced two sentences earlier.

Non-blocking, regression evidence. Fixed: "The new tests check the backup error box, the restore error box, the restore result box and the restore log, each once with an ordinary text and once with markup. The four runs with markup fail without the fix, and all eight pass with it." The openQA sentence stays as an expectation with its reason.

Non-blocking, proof link, screenshots and coordination. Fixed: "Logs, captures and both patches: <URL>". One capture pair stays; the second pair and the Debian build stay on the proof page. #451 re-checked on 15 Dec (anonymous API): open, `mergeable_state: dirty`, its files include `qubesmanager/tests/test_restore.py`, `backup.py`, `restore.py` and `utils.py`. No `Fixes` or `Requires:` line.

Non-blocking, fold selection and vocabulary. Fixed: the first note says "The log names each whole-screen capture."; the notes use "official", "patched" and "official again" and keep `arm1-stock` and the others only as the names the files and logs use; both "about 45,000 characters" phrases are gone.

Non-blocking, trace completeness and body size. Fixed: the marked omission stays; each CI summary is labelled "CI summary:" with a direct link to the folder of that run's full logs.

Non-blocking, disclosure. Kept in place and order; the S6 warning on the model line is recorded in the lane notes as the fixed form of that line. The reviewer list is compiled from the final round's SUMMARY.md and the critic transcripts.

## ai-gateway/gemini/gemini-4-neon

Blocking 1 (crash sentence without SIGSEGV; eight-word subject). Fixed: "Another SVG, from the Qt SVG tests, killed the Template Manager with a segmentation fault in the Qt GUI library. On its own, that crash is a denial of service." The subject is two words; the segmentation fault in `libQt6Gui.so.6.8.3` is what dom0's journal records. It doesn't say memory corruption (see the answer to Opus below).

Blocking 2 (context conflicts). Fixed, as for Astra's blocking 3.

Blocking 3 ("the CI jobs pass" for local runs; "The four new tests with markup" without antecedent). Fixed: "I also ran the commands of the repository's CI jobs in Fedora 44 and Fedora 41 containers, and they pass with this commit." The tests are introduced before they are counted (see Astra, regression evidence).

Blocking 4 (first fold note contradicts the scenario order). Fixed: the note no longer claims an order beyond "the `=== scenario` lines, in that order"; it says the scenarios mix normal use with text from a compromised qube.

Blocking 5 (D0 coherence). Fixed: (1) no colon frame, indefinite "a test SVG image" and "a test PDF image"; (2) "the official and the patched package gave identical pixels"; (3) "every place" and "The Template Manager places" are gone ("the three tools", "The Template Manager changes"); Qubes OS 4.3.2 and the official package are named once, in the second paragraph, and the verification paragraph names only the rebuilt package.

Non-blocking 1 (repeated "has to"; trigger missing for the backup qube). Fixed, see Astra's opening point.

Non-blocking 2 (broaden to Qt's image plugins). Fixed: "The image data goes to the Qt image plugins in dom0, including those for SVG and PDF, so the qube can attempt to exploit a bug in them." This is the commit message's own scope ("Qt's image plugins, SVG and PDF included"); what was shown stays SVG and PDF.

Non-blocking 3 (paragraph 5 bundles four topics; "Record:"). Fixed: the live regression checks and the tests are two paragraphs; the link is its own line with a label.

Non-blocking 4 (future modality for the rebase). Fixed: "so whichever is merged second will need a rebase."

Non-blocking 5 (run labels and directory links). Fixed: the first fold note defines all three names ("arm 1 (`arm1-stock`, official package), arm 2 (`arm2-patched`) and arm 3 (`arm3-stock-again`, official package again)"), the pixel note mentions the comparison with the repeated official run, and directory links use `/tree/`.

Choice (keep the title, keep the mechanism in the commit, keep the seven folds). Kept.

## anthropic/claude-opus-5-5

Blocking 1 (context-conflict claim). Fixed, as for Astra's blocking 3, with almost the suggested sentence.

Non-blocking, backup precondition. Fixed: "by making a backup to it or a restore from it fail."

Non-blocking, unlike subjects joined by "or", loose "which". Fixed: "This happens when the user selects ..., or when the UpdateVM makes a template operation fail."

Non-blocking, backticks on `sys-firewall`. Rejected. With the backticks, `style-check` warns that the first sentence names code ("WARN lead: the first sentence names code"), and D2.1 wants sentence 1 free of code names. A qube name is a name the user sees, not code: QSBs write qube names plain. So every qube name in the text and the folds is plain now (sys-firewall, sys-usb), which keeps one form per kind of name (W9); package, repository and file names keep their backticks.

Non-blocking, "plugins" and "decoders" for one thing. Fixed: "... so the qube can attempt to exploit a bug in them."

Non-blocking, verbless frame. Fixed: the second paragraph opens with a main clause that names the test system once ("I tested this on Qubes OS 4.3.2 in a virtual machine, ..."), and the result follows as "With the official `qubes-manager-4.3.25-1`, dom0 drew ...".

Non-blocking, keep the DoS framing and no CVE. Kept. The crash sentence now says "a segmentation fault in the Qt GUI library" (Neon's blocking 1), which is the journal's record, and still "On its own, that crash is a denial of service"; nothing about memory corruption or the advisory.

Non-blocking, "stand-in services". Fixed: "with test scripts in the UpdateVM and the backup qube that sent text with `<img>` tags". The folds say "test scripts" too, so one term names them.

Non-blocking, "the CI jobs pass with it". Fixed, see Neon's blocking 3.

Non-blocking, two causes in one sentence. Fixed: split into two sentences.

Non-blocking, "top panel aside". Fixed: "Below the top panel, the official and the patched package gave identical pixels for ...".

Non-blocking, "Record:". Fixed: "Logs, captures and both patches:".

Non-blocking, internal run names in the notes. Fixed, see Neon's non-blocking 5.

Non-blocking, "patch and testing". Kept: the patch lane's SUMMARY.md lists the patch, its tests, the cherry-pick, the live driver and stand-ins, the proof README and `traces.md` as its own work, every assistant message on Claude Fable 5.2. The model line now also splits code review (the patch council) from text review (this council) and names every text author from the transcripts: Claude Fable 5.2 (attempt 1, 95 messages), Claude Fable 5.1 (attempt 2, 70 messages; attempt 3, 1 message) and Claude Opus 5.5 (this attempt).

Non-blocking, body size. Kept: the body stays below 65,536 characters with all seven folds; the size is printed by `build_body.py` and recorded in the lane notes.
