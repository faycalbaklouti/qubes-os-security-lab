# Kicksecure/open-link-confirmation#6: refuse arguments that start with `-`

With the stock package, a link argument that starts with a dash reaches Tor Browser as an option, so Tor Browser creates a new profile. This revision of [#6](https://github.com/Kicksecure/open-link-confirmation/pull/6) refuses such arguments with an error dialog, and no browser or Qubes tool runs. Normal links still open as before.

| | |
|---|---|
| Base | `master` `064fb33cfbbfd9559f4fcdc9e07a482280eff0c3` |
| Revision | commit `41ff6c8e465c6ae383313b63783859d38c14015d`, tree `85d1885197c24e7147d31867289de7e482fe67f8` (+19/-1, one file) |
| Previous PR head | `8342bc5541e3d5b89f6940d4abe7a580aac7bc37` (+24/-1), replaced |

## Results

| Check | Stock (base) | Patched (revision) | Reverted (base again) |
|---|---|---|---|
| Qubes: `link_confirmation_for_links=0 x-www-browser -CreateProfile <name>` | exit 0, profile created | refused, no profile | exit 0, profile created |
| Qubes: `x-www-browser https://check.torproject.org/ -CreateProfile <name>` | not run | refused, no profile | not run |
| Qubes: default settings, `-CreateProfile <name>` | Confirm Open dialog offers to open it (screenshot 1) | refusal dialog (screenshot 2) | not run |
| Qubes: normal URL | | Confirm Open dialog (screenshot 3); with the dialog off, Tor Browser starts with the URL | |
| Container: 8 argument cases, recording stand-in browser | all 8 reach the browser unchanged | 4 `-` cases refused (exit 1, browser not called), `--new-window https://example.org/` among them; 4 others reach it unchanged | |
| Container: TemplateVM redirect, recording stand-in `qvm-open-in-dvm` | `-CreateProfile x` passed to the tool | refused, tool not called; normal URL passed unchanged | |
| Container: dist-ai suite (the repository's CI tests) | 63/63, 5/5, 1/1 | 63/63, 5/5, 1/1 | |

The patched Qubes refusals show exit code 124, not 1. The refusal dialog waits for OK, so the 120 second timeout of the harness ended each run. In the container the stand-in dialog returns at once, and the exit code is 1.

## Where it ran

- Qubes OS 4.3.2 with `qubes-core-dom0-4.3.53-1.fc41` and Xen 4.19.6, in a virtual machine. Versions and host details are in [`environment.txt`](environment.txt).
- A throwaway qube based on `whonix-workstation-18` (Debian 13.5) with no net qube. The logs call it `test-ws`, and the title bars in the screenshots show its lab name. It was removed after the run.
- Packages built with `dpkg-buildpackage` in a Debian trixie container, one from the base and one from the revision. Their script hashes are in the log and in [`environment.txt`](environment.txt).
- The same dependencies in all three arms: current upstream `helper-scripts` and `msgcollector`. The template's own `msgcollector` is too old for this script, because it has no `generic_gui_message.py`.
- Tor Browser came from the template. Three libraries that the newer `helper-scripts` needs came from Debian trixie, since the qube has no network.

## Screenshots (full dom0 screen, 1280x800)

1. Stock, default settings: the Confirm Open dialog offers to open `-CreateProfile olcv3_base_gui` in Tor Browser as a link.

   ![Stock: Confirm Open dialog for -CreateProfile](screens/1-base-dialog.png)

2. Patched: the refusal dialog for the same kind of input.

   ![Patched: Link Confirm Open ERROR refusing -CreateProfile](screens/2-head-refusal.png)

3. Patched, normal URL: the usual Confirm Open dialog.

   ![Patched: Confirm Open dialog for https://check.torproject.org/](screens/3-head-normal-confirm.png)

The taskbar in screenshots 2 and 3 also shows "open-link-confirmation bug" windows. They come from the harness: it closes each dialog with `pkill`, and the script's error handler then opens its bug dialog. The base script does the same (`pkill-dialog-check.sh`: a killed Confirm Open dialog is followed by the bug dialog).

## Not covered

- The TemplateVM step on Qubes captured no stand-in output, because the script stores the tool's output in a variable. The container check `templatevm-redirect-check.sh` covers that path instead.
- I didn't run the real `qvm-open-in-dvm`, a Whonix-Gateway or a plain Kicksecure install. The new check runs before the script chooses between those paths.
- I ran no browser other than Tor Browser here. Issue [#5](https://github.com/Kicksecure/open-link-confirmation/issues/5) shows with Debian's own browsers why `--` isn't enough.

## Files

- [`logs/e2e-qubes.log`](logs/e2e-qubes.log): the full Qubes run (stock, patched, regression, reverted), from [`e2e-driver.sh`](e2e-driver.sh).
- [`logs/argument-cases-container.log`](logs/argument-cases-container.log): the eight argument cases, from [`argument-cases-harness.sh`](argument-cases-harness.sh).
- [`logs/templatevm-redirect-container.log`](logs/templatevm-redirect-container.log): the TemplateVM redirect, from [`templatevm-redirect-check.sh`](templatevm-redirect-check.sh).
- The repository's CI test suite from `org-ai-assisted/dist-ai` on the base, this revision and the previous head: [base](logs/dist-ai-suite-base.log), [revision](logs/dist-ai-suite-head.log), [previous head](logs/dist-ai-suite-old-head.log).
- [`pkill-dialog-check.sh`](pkill-dialog-check.sh): the base script's error handler after a killed dialog.

Written with AI assistance: an AI agent built the packages, ran every test above, checked the screenshots and wrote this page.

<!-- models: Kicksecure/open-link-confirmation#6 -->
## Models used for each step of Kicksecure/open-link-confirmation#6

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB/attribution.json after DEEP-ATTRIB: found in the 9-12 Dec expansion passes; no record names the session that found it) |
| verification | Claude Opus 5.5 (this lane, 16 Dec: three-arm Qubes OS 4.3.2 run with Tor Browser, container argument and TemplateVM harnesses, the dist-ai suite on base, old head and new head; screenshots checked by eye). Earlier 13 Dec Qubes run on the old head: Gemini 4 Carbon (lane L5b), superseded and not reused. The `--new-window` container case (8th argument case) added and run by Claude Opus 5.5 on 16 Dec after the hold |
| code | Claude Opus 5.5 (this lane, 16 Dec: every line of commit 41ff6c8e written in this session; writer gate pick while Fable 5.2 access is constrained; transcript /srv/lanes/RESUBMIT-V3-Kicksecure-open-link-confirmation/out.jsonl on aws2, all assistant messages claude-opus-5-5). Replaced commit 8342bc55: Claude Opus 5.5 for 14 of its 16 added lines (DEEP-ATTRIB), not reused |
| tests | none added in the repository: its tests live in org-ai-assisted/dist-ai (repository AGENTS.md); harnesses on the proof page by Claude Opus 5.5 |
| review | earlier pre-posting review: unknown (attribution.json; judge lane JQ-L5b left no session record), GPT 6.3 Astra: plan round 1 (blocking, all points answered), shape round 2 on tree 85d18851 (ship), prose round 3 cut-only with reader test (clean), this council, GPT 6.3 Astra: prose round 1 of RESUBMIT-V3-Kicksecure-open-link-confirmation-PR-6-body-r2, cut-only with reader test (clean), on the regenerated body after the hold |
| text | Claude Opus 5.5 via prose_writer.py (writer gate pick, clean context, regenerated 16 Dec after the pre-judge hold from the updated FACTS.md), edited by Claude Opus 5.5 in this lane before the round (trailer order, testing fold, decisive-lines folds, disclosure sentence), cut by GPT 6.3 Astra in body-r2 round 1; final body is that cut text byte for byte. Proof README by Claude Opus 5.5. Earlier bodies (Gemini 4 Neon original, Gemini 4 Carbon L5b edit, the round-3 body of this lane) replaced |
| kind judgement | unknown for the original tag (no record in attribution.json); [bug:low] kept unchanged by Claude Opus 5.5 in this lane, the same tag as issue #5, not re-judged |
<!-- /models: Kicksecure/open-link-confirmation#6 -->
