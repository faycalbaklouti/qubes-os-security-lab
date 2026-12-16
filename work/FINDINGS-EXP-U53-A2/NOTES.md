# FINDINGS-EXP-U53-A2 lane notes

Continues FINDINGS-EXP-U53 (stranded on lanes4 since about 19:59 UTC on 15 Dec). Runs on aws2.

skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-submission-council 2026-12-16T10:23:25Z
session model: claude-opus-5-5 (PI_MODEL; the writer gate moved the lane from anthropic/claude-fable-5-2 to anthropic/claude-opus-5-5 at 2026-12-16T10:21:46Z because Fable was unavailable). No context compaction so far.

## Recovered state
- FINDINGS-EXP-U53 left PLAN.md, an embed patch and the six original PNGs on aws. Its docs.patch was only on lanes4; the copy judged in its council round 1 (COUNCIL/FINDINGS-EXP-U53/round-1/inputs/docs.patch, 59 files) was applied to a fresh clone at 9527352584f1, and the two pages were replaced by their round-2 versions (round-2/inputs/docs-prose.patch). Two files its README linked existed only on lanes4 (source-checks.log, harness/marionette-snippets.js); both were made again (see below).
- Its FILES.txt on aws is broken (59 lines of "\1"); ignored.

## Checks of the proof folder
- 45 of 59 files are byte-identical to the finder's or verifier's scrubbed sources. The other 14 differ only by role-name substitutions (e2e-exp-u53-persist -> persist, e2e-exp-u53-dvm -> fedora-dvm, e2e-exp-u53-esr-dvm -> debian-esr-dvm, e2e-exp-u53-tb-dvm -> whonix-dvm, e2e-exp-u53-persist2 -> persist2, e2e-u53ver-persist -> persist, e2e-u53ver-dvm -> fedora-dvm, the lab description -> "system: Qubes OS 4.3.2 as a KVM guest, KSM on at the KVM host", perf2bm -> bare-metal-host) and, in bare-metal/static-checks.log, internal tmp paths -> stock-packages/, patched-packages/, upstream-3bf9c08/.
- 22 generated disposable names mapped to role names (disposable-aliases.json); a regex over every file finds no disp<digits> left. Line counts unchanged.
- Leak scan of the folder: no host names, IP addresses (only package versions matched), instance IDs, internal paths or lane names; test labels (U53-A1 ...) and file names such as /tmp/u53-print-test.pdf stay.
- Every excerpt line in the README folds (4 log excerpts, 180 lines) is found verbatim in the published logs after the stated shortenings; the first-run tab table matches the JSON dumps, except that Tor Browser null-principal rows drop the ^privateBrowsingId suffix, which the fold now says.
- harness/self-check-test.sh re-run with GNU awk 5.2.1 and mawk 1.3.4: same output as the published log.
- source-checks.sh run 16 Dec 10:33:53 UTC: both upstream heads 3bf9c085c87d, patch tree 18b47a002b2a, combined diff identical, 8 hashes as in the README.
- Code claims of the clean list read against upstream 3bf9c08 (split-browser, split-browser-bookmark, -pretty, -pretty2url, -login, -login-fields, -cmd, split-browser-disp, sb.js, 10-defaults.bash, 14-no-nags.js, desktop files, README line 40): all hold.

## Screenshots
- Covered in all six: the disposable name in the Firefox title bar (each row filled with its own background colour), and in patched-ctrl-shift-s-filecopy-prompt.png also the Source field (white). The persistent qube's name was already covered by the finder. All six viewed after the change.

## Style check (WARN answers)
- Audit page and README: one WARN each, S6 long_sentence on the "Models used:" line, which is the tracker's fixed one-line form (other pages carry the same WARN).
- Earlier FAILs fixed: links into work/EXP-U8*/ (lane IDs in paths) removed from the audit page; the snippets page got its model line and disclosure.

## Hooks
- comment-checker on srccheck/run.sh (published as source-checks.sh): the one header line says what the script checks and when; kept.
- The snippet file was first written as .js; it can't parse (four function bodies) and needed comments as labels, so it became harness/marionette-snippets.md with the snippets unchanged in fenced blocks. No JS language server needed.

## Council and final checks
- FINDINGS-EXP-U53-A2 round 1 (plan): GPT 6.3 Astra, 4 blocking points, all answered (round-1/RESPONSES.md); 4A chosen for the snippets.
- Round 2 (prose, four texts): clean. Cut texts taken; required facts restored and skimmed sentences handled as listed in round-2/RESPONSES.md; one sentence added at a reader's request, so round 3 judged the final texts.
- Round 3 (prose, final texts): clean. Cut texts taken with the restorations in round-3/RESPONSES.md. Last allowed round.
- After the last edit: style check 0 FAIL (one S6 WARN on each "Models used:" line), render check 0 errors, the ten README code blocks byte-identical to the checked excerpts, publisher sequence and screenshot step tested on a fresh clone at the base (apply 0, 62 files, check_index PASS, test_index 10 passed, secret_scan PASS, PNGs as LFS pointers).
