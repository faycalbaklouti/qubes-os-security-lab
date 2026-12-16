# PR-102 plan: QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102, rework to the 15 Dec standard

The problem. The GUI domain formula only appends an interface qube's entries to dom0's global Admin API include files. After a user lowers `admin-global-permissions` from `rwx` to `ro` in pillar, or removes it, and applies the state again, the `rwx` entries stay while Salt reports success. PR #102 fixes this in the `gui_common` macro, but its 61,782-character body was written before 15 Dec: the testing narration is visible, four folds hold long transcripts, and it ends with the older `Models used:` line.

## Code: keep or rewrite

- A. Keep the commit (head `0fa1b879`, tree `af8ca7f5`). One loop over `ro` and `rwx` in `gui_common`: `file.append` writes the entries for the value pillar sets, and `file.replace` removes the state's own three lines from the other file. 15 insertions, 15 deletions. The pillar lookup and the entry text each go from 2 copies to 1.
- B. Keep the two `if` blocks and add a `file.replace` to each. Same behaviour, but the removal is written twice (C3.7).
- C. `file.line` with `mode: delete` (six states per qube), or `file.blockreplace` with markers (changes the shared file's format and misses entries that earlier formula versions wrote).

Maintainers' preference: A. The repository already removes lines with `file.replace`, `pattern` and `repl` (`qvm/usb-keyboard.sls`, Marek's code). The guide names `gui_common` as the place to reuse. marmarek asks for minimal policy grants ("This is very broad, and unnecessary", #73), and A removes only the lines the state writes. The repository has no unit tests (CI only builds), so the one fix commit already meets the 15 Dec commit rule. The same tree got `ship` from three critics in shape round 3 (COUNCIL/EXP-U51-01-FABLE, 14 Dec). Plan: keep A, and run a new shape round on tree `af8ca7f5` as the last code review.

## Text: what the maintainer needs first

1. What breaks: the lowered permission doesn't take effect, and the state run still reports success.
2. Security grounds: whoever controls the interface qube can still create qubes and set global properties in dom0 after the user lowered the permission. Opt-in GUI domain, with the permission changed after setup. Shown on Qubes OS 4.3.2 with the stock 4.3.19 package.
3. Cause and fix, in behaviour terms: the state appends only. Now it also removes its own entries from the other file, and removes both sets when pillar sets neither value.
4. One upgrade note that may change the decision: a system that already lowered the permission needs one more state run after the update.

Options:

- T1. A new body from FACTS.md through prose_writer.py. The visible part is three short paragraphs. Then the bold Testing and verification fold with three to five sentences and the proof link. Then one plain fold "Decisive output" with the before lines (main) and the after lines (this commit). Then `Fixes QubesOS/qubes-issues#11416` and the one-sentence disclosure.
- T2. The commit body as the visible text (D2.1 allows it for a one-commit PR). But its first sentence names the pillar key, and the security grounds don't come first.
- T3. Keep the present visible text and drop only the transcripts. The testing paragraph would stay visible, against marmarek's 15 Dec request.

Maintainers' preference: T1. Merged bodies in this repository are one to three plain paragraphs plus the issue line (#96, #82 and #72 by marmarek). On 15 Dec marmarek asked for a concise what-and-why for the package maintainer, with testing kept out of the description.

Decisive lines (verbatim, from the published logs, which the proof README also quotes):

- Before, `run-main-4.4.0.log` step 2: the grep shows three `sys-gui` lines left in `admin-global-rwx`. `admin.vm.Create.AppVM` returns exit 0 with "dom0: qube created-from-gui exists", and `admin.property.Set` returns exit 0 with "stats_interval is 6 (was 3)". The run ends with "checks: 15, failed: 11".
- After, `run-fix-4.4.0.log`, same step: the grep shows only the `admin-global-ro` lines. Both write calls print "Request refused" with exit 126, and the run ends with "checks: 15, failed: 0".
- Left out of the folds: the stock and reverted runs (same as main; the proof page table has them), the release4.3 build (one clause in the testing fold), and the 15 check lines (the proof page's "Must keep working" table).

The title stays `Remove stale global permissions of interface qubes [sec:low]`: the commit subject plus the tag, and the same tag as #11416. There is no reply, because nobody commented.

Disclosure, added by this lane after the writer: `Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 in a virtual machine, with nothing checked by hand.`

Questions for the critic: is keeping the code right? Should the upgrade note stay visible? Should "Decisive output" be one fold or two (before and after)?

## Decision after round 1 (GPT 6.3 Astra; answers in COUNCIL/RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-2-PR-102/round-1/RESPONSES.md)

- Code: A, unchanged. The critic agreed. The last code review is the shape round on tree af8ca7f5 (round 2). One correction: `qvm/usb-keyboard.sls` uses `file.replace` with `pattern` and `repl` to substitute a kernel option (Marek's code, by `git blame`), not to remove lines. So it shows the idiom, not an earlier removal.
- Text: T1, revised. Lead: "An interface qube keeps global write access to the Admin API after you lower its permissions in pillar and apply the state again." The security grounds follow, with one clause of what was shown and on what. Then the cause and fix, with the qualification "The state removes only lines in the exact form it writes, whoever added them", the both-sets rule (no key, another value, disabled pillar top), and the commit's upgrade sentence.
- Folds: the bold Testing and verification fold (three to five sentences: dom0-only state run on Qubes OS 4.3.2, before and after, the release4.3 cherry-pick, the two variants only rendered, proof link). Then three plain folds: before (main step 2), after (this commit step 2, with the read calls that still work) and regression (this commit step 3, unchanged pillar, plus `checks: 15, failed: 0`).
- Disclosure: unchanged (the brief asks for who ran the tests and where). The proof page's per-PR model table comes from the pipeline.
