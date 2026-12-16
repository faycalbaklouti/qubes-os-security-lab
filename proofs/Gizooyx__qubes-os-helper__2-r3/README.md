# Gizooyx/qubes-os-helper#2, revised: copy only the requested folder or formula from a qube

When qubes-os-helper copies a folder or a Salt formula from a qube into dom0, a compromised qube controls what dom0 receives. This was tested on Qubes OS 4.3.2 with a qube standing in for a compromised one. It replaced dom0's `.bashrc` and wrote a top file and a module folder into the Salt folder as root. It also planted a symlink that a later copy wrote through. A hard link made dom0's shell history part of a fetched folder, and the File transfer tab then sent that history back to the qube. With the revised pull request, each of these is refused or has no effect, and ordinary folders, files and formulas copy as before.

The revision has two commits on main at `53da352`. The fix commit changes `qubes_helper/core.py` and one line of the Salt formulas tab (git tree `72e8551`). The tests commit adds four tests to `tests/test_core.py` (git tree `cf56cba`). Signing the commits for the push changes their IDs, not these trees.

## How it was run

- The run took place on 16 Dec 2026 at 03:06 UTC.
- dom0 is a bare-metal Qubes OS 4.3.2 install with Xen 4.19.6, kernel 6.18.66, GNU tar 1.35 and qubes-core-dom0 4.3.53. Kernel samepage merging is off.
- The source qube is a throwaway Fedora 44 qube without network. For the test folders, a wrapper in front of `tar` sends a prepared archive instead of the requested folder. Every other call runs the real `tar`.
- dom0 runs the helper's own code. Each case calls the function the tab calls, with the arguments that version of the tab passes, and runs the generated script with `bash -c`, as the GUI's command runner does. The revision's Salt tab passes `untrusted=True` for the list from a qube, so the run does too.
- Scratch folders stand in for the home folder and `/srv/salt`. The scratch home folder already holds a `.bashrc` and a `.bash_history`, and the scratch Salt folder holds a top file.
- Each case ran with three versions of the core module: the one on main, the revision's, and the revision's with the fix commit reverted. The reverted file is the same as the one on main (git blob `98d2c47`), and the revision's file is blob `47194da`.

## Results

| Case | Main and reverted | Revision |
|---|---|---|
| Salt formulas tab, Detect | lists `_grains`, `_modules`, `my-valid-formula`, `top.sls` | lists `my-valid-formula` |
| Salt formulas tab, the list of formulas already in `/srv/salt` (`_foo`, `local-formula`) | lists both | lists both |
| Fetch a folder into the home folder; the archive also holds `.bashrc` | dom0's `.bashrc` replaced by the qube's | `.bashrc` unchanged |
| Copy a formula into `/srv/salt`; the archive also holds `top.sls` and `_modules/` | both written, as root | neither written |
| Fetch a truncated archive holding a symlink, then fetch again through the link | the link stays, and the second fetch writes `planted.txt` outside the destination | nothing extracted, nothing written outside |
| Fetch a folder with a symlink followed by 100,000 entries, 3 runs | the link extracted in 3 of 3 | refused in 3 of 3 |
| Fetch a folder holding a hard link to `.bash_history`, then send it to the qube with the File transfer tab | the qube reads dom0's `.bash_history` | refused at the fetch |
| Fetch a folder named `--to-command=touch PWNED` | copied, nothing run | copied, nothing run |
| A plain folder, a folder with a space in its name, a single file, a valid formula | copied, SHA-256 matches | copied, SHA-256 matches |
| A folder holding two names for one file | copied | refused |

The last row is a behaviour change. The listing can't tell a hard link between two files of the folder from one that names a file dom0 already has, so the revision refuses both. The other change: Detect no longer lists a formula folder in a qube whose name doesn't fit the rule, such as one with a dot.

The folder named like a tar option checks that the revision takes the requested name as a name, now that it passes that name to tar. `tar-option-check.log` shows what the separator before the name prevents: without it, GNU tar read that name as an option and ran the command.

`trace-2026-12-15-symlink-only-check.log` ran the same cases on 15 Dec with an earlier draft. That draft extracted only the requested name but refused only symlinks. It blocked every case except the hard link, where the qube still read dom0's `.bash_history`. So the revision accepts only plain files and folders.

Copied formula files keep the owner and mode bits from the archive, as before. That gives a qube nothing, as `dom0-facts.log` shows. The Salt folder is `drwxr-x--- root:root` as packaged, and the root group has no members. The desktop user can't enter the folder and already has passwordless root anyway.

## Unit tests

`pytest tests/` passes 119 tests on main, 119 at the fix commit and 123 at the tests commit. The four new tests fail on main and with the fix commit reverted. Undoing one part of the fix at a time fails only the test for that part (`unit-tests.log`). The truncated-archive test failed in 20 of 20 runs on main and passed in 20 of 20 with the fix. ruff 0.6.9, the version the repository's pre-commit file pins, reports the same three findings on main and on the revision (`lint.log`).

## Not covered

The GUI itself wasn't clicked through. The run calls the same functions with the same arguments and runs the scripts the way the GUI's command runner does. The other direction, from dom0 to a qube, extracts inside the qube and isn't changed.

## Files

- `trace-live.log`: the run above, as printed.
- `trace-2026-12-15-symlink-only-check.log`: the same cases for the earlier draft that refused only symlinks.
- `unit-tests.log`: the unit-test runs from `harness/arms.sh`.
- `lint.log`: ruff and black on main and on the revision.
- `tar-option-check.log`: one member name passed to tar with and without the separator.
- `local-list-check.log`: the list of local formulas before and after the change that limited the name rule to qubes.
- `dom0-facts.log`: the sudo rule, the login accounts, the root group and the mode of the Salt folder in dom0.
- `harness/qube_setup.sh`: prepares the source qube, run as root in it.
- `harness/run_all.sh`: runs every case in dom0, as root, for each version.
- `harness/run_variant.py`: the cases for one version, run by `run_all.sh` as the desktop user.

## Running it again

Create a qube named `untrusted-src` without network. Copy `harness/` to `/var/tmp/qoh-e2e/harness/` in dom0. Put each version of the core module in `/var/tmp/qoh-e2e/core/<version>/core.py`, with its git blob hash in a file named `blob` beside it. Then run in dom0:

```sh
qvm-run -u root --pass-io untrusted-src 'bash -s' < /var/tmp/qoh-e2e/harness/qube_setup.sh
sudo bash /var/tmp/qoh-e2e/harness/run_all.sh
```

The qube and folder names in these files are role names. The run itself used names unique to the shared test host.

Models used: finding by an unrecorded model during the audit of 9 to 12 Dec, first version of the patch by Gemini 4 Carbon (replaced by this revision), this revision's code and tests, written again on 16 Dec, by Claude Opus 5.5, unit-test runs, live runs and this page by Claude Opus 5.5, review of the plan, the patch and the final tree by GPT 6.3 Astra, pull request text by Claude Opus 5.5 with cuts and reader checks by GPT 6.3 Astra.

Written with AI assistance.

<!-- models: Gizooyx/qubes-os-helper#2 -->
## Models used for each step of Gizooyx/qubes-os-helper#2

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | not recorded: an AI model in the 9-12 Dec passes (RESUBMIT-ATTRIB item for #2: "finding by unknown") |
| first version patch replaced | Gemini 4 Carbon (ddc2c72; RESUBMIT-ATTRIB: 5 of its 8 distinct added lines) |
| first live verification 12 dec | Claude Opus 5.5 (lane L8, per RESUBMIT-ATTRIB) |
| this revision code tests commits live runs proof page facts item | Claude Opus 5.5 (this lane): unit-test arms, live runs at 01:31 and 03:06 UTC on 16 Dec, proof pages r2 and r3, FACTS.md, queue item |
| review | GPT 6.3 Astra: code council rounds 1 (plan), 2 (patch) and 3 (shape) on the earlier tree, and the shape round RESUBMIT-V3-Gizooyx-qubes-os-helper-2-code-v4 round 1 on tree cf56cba5 (ship, 0 blocking; actual model gpt-6.3-astra); the author family is Anthropic |
| text | Claude Opus 5.5 through prose_writer.py (MODEL.txt claude-opus-5-5), cut in three cut-only rounds with reader checks by GPT 6.3 Astra; closing sentence, restorations and deletions after each round by Claude Opus 5.5 (this lane) |
| text revision after prejudge hold | Claude Opus 5.5 (this lane, claude-opus-5-5): moved the cause bullet into prose and restored "or treating it as an option"; one cut-only prose round by GPT 6.3 Astra (clean), cuts taken, "I showed this on Qubes OS 4.3.2" restored by Claude Opus 5.5 |
| code tests written again 16 dec | Claude Opus 5.5 (this lane RESUBMIT-V3-Gizooyx-qubes-os-helper, aws2 session 01a27cc4, claude-opus-5-5): every changed line of core.py, tabs/salt_formulas.py and tests/test_core.py written with its own edits from main, after the pre-judge's authorship hold; the 15 Dec code of lane RESUBMIT-CODE-Gizooyx-qubes-os-helper (no transcript) is no longer in the tree |
| title | Claude Opus 5.5 (this lane, claude-opus-5-5): title = fix commit subject plus tag, written as pr-title.txt; plan round and cut-only prose round by GPT 6.3 Astra (both clean, 0 cuts). Replaces the live title written by Gemini 4 Neon (RESUBMIT-ATTRIB). |
<!-- /models: Gizooyx/qubes-os-helper#2 -->

<!-- models: Gizooyx/qubes-os-helper#1 -->
## Models used for each step of Gizooyx/qubes-os-helper#1

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown |
| verification | Claude Opus 5.5 (L8 live run; RESUBMIT-V3-Gizooyx-qubes-os-helper live run of 16 Dec) |
| review | Claude Opus 5.5 (CJ-TR2d) |
| fact sheet hold fix plan and edits after council | Claude Opus 5.5 (this lane): corrected FACTS.md, hold-fix plan, removal of the writer's stray title line and Commitment section, the restored shown-ground sentence, cause permalink and install-the-fix workaround, queue item |
| text | Claude Fable 5.1 (prose_writer.py clean-context writer; MODEL.txt: claude-fable-5-1), from the corrected FACTS.md and three examples |
| prose council | GPT 6.3 Astra (openai/gpt-6.3-astra): cut-only prose rounds 1 and 2 on this text, with its cuts kept in the final body, and its reader checks; the title's cut and reader check in round 1 ran on Gemini 4 Neon (ai-gateway), with 0 cuts, so no Gemini text is in the title or body |
| plan council | GPT 6.3 Astra: hold-fix plan rounds 1-3 (COUNCIL/RESUBMIT-V3-ISSUES-other-1-holdfix); its points corrected FACTS.md |
<!-- /models: Gizooyx/qubes-os-helper#1 -->
