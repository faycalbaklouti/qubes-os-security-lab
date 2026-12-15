# RESUBMIT-CODE-desktop-linux-manager-w2: lane notes

Lane: bring QubesOS/qubes-desktop-linux-manager#365 and #368 in line with the rules of 14 Dec, as their code author.
Writer model of this run: Claude Opus 5.5 (`anthropic/claude-opus-5-5`; PI_MODEL=claude-opus-5-5). The writer gate found Fable 5.2 unavailable at start (family.note, 11:55 and 13:31 UTC), and the 15 Dec rule names Opus 5.5 as the writer while Fable 5.2 access is constrained.

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-15T13:33Z
guide read: qubes-desktop-linux-manager (installed references/repos/qubes-desktop-linux-manager.md, read at 364dc8a94d3d) and families/desktop-ui.md 2026-12-15T13:33Z

## Resume check (15 Dec 13:31 UTC)
- The previous run (attempt-1, 11:55-13:10 UTC, Opus 5.5) ended after 20 assistant turns in a row with errors. It read the skills, the two PR snapshots and the gui-daemon paste code, cloned the repository on aws2, and wrote nothing on the lab host. It started no VM, lab, build, lock or monitor.
- Base: upstream main 364dc8a94d3d (unchanged since the guide was read). PR 365 head ce1a405d (base d5aefb9), PR 368 head 2818fba1 (base 364dc8a).

## State of the two PRs (snapshot and anonymous API, 15 Dec)
- #365 `gtk_utils: enforce size limit and write clipboard metadata on dom0 copy [bug:mid]`: open, no review, only the Codecov comment. No linked issue. 4 files, +204 -10 (74 changed lines outside tests, 175 test lines).
- #368 `qui-updater: refresh details pane on selection changes [bug:low]`: open, no review, only the Codecov comment. Fixes the user report QubesOS/qubes-issues#10117. 2 files, +83 -2 (9 changed lines outside tests, 76 test lines). Its commit carries `Co-authored-by: sisyphus-dev-ai`.
- Nobody asked for either change in a review or comment, so neither item gets a reply file.
- Duplicate check: docs/submissions.md lists each PR once (ours); the only other open clipboard PR in the repository is HW42's #361 (size limits in qui-clipboard's own dom0 copy, not gtk_utils). No other open PR touches the updater selection.

## Model route (15 Dec 14:3x UTC)
The retry engine moved this session from `anthropic/claude-opus-5-5` to `ai-gateway-anthropic/claude-opus-5-5` (same model, other route) after a provider error. Everything is still written by Claude Opus 5.5.

## PR 365: what the code does today and who owns it
- The stale state is `qubes-clipboard.bin.metadata`. qubes-guid reads it on every copy and paste: `clipboard_holds_image()` decides image or text from `data_type`, and `get_clipboard_xevent_timestamp()` returns `METADATA_NO_FILE` ("no other operation happened yet") when the file is missing, `METADATA_ERROR` when it is empty or broken (gui-daemon main 4d8c2519 and release4.3 0542143 alike).
- Image clipboard support: fepitre's 3c27009 (qui/clipboard.py, 1 Oct 2026, qubes-issues#9833) on main only; `gtk_utils.copy_to_global_clipboard()` was not changed with it.
- Owner: `copy_to_global_clipboard()` (callers: thisdevice_handler.py:256, progress_page.py:417).
- Duplication counts (C3.7): metadata writer: 1 place on base, 1 on the revision (2 on the PR head, which copied write_metadata()'s 15 fields). Clipboard path constants in gtk_utils.py: 4 on base, 5 on the revision; `qui/clipboard.py` defines the same paths, as on base, because gtk_utils can't import qui.clipboard (its import sets the asyncio loop policy and loads the menu dismisser). The PR head added 4 constants there.
- Left out of the revision: the size limit (HW42's open #361 adds one to qui-clipboard), umask on the lock file, the monotonic clock, the write order, the empty-text check, the updater error dialog. None has a symptom shown.
- Security: not claimed. An attacker in qube A can't make dom0 run the copy button, and the user copied from A first; a deny rule for A->B with allow for dom0->B would be passed by the stale image, but nothing showed such a policy in use. Kind stays bug, as the priority judge set.

## PR 368: owner
- Owner: the progress list's `Gtk.TreeSelection`. Pane update on row choice: 1 place on base (`row_selected()`), 1 on the revision (`selection_changed()`); `show()` resets the pane on both.
- Production file kept byte for byte (sha256 d4e936b6...a0381 on main). The 13 Dec live run installed release4.3's progress_page.py plus this change: cherry-picking the commit onto origin/release4.3 gives sha256 736deb37...a9c8, the file recorded in that run's after arm; release4.3's own file is 2ee0f0ab...a2ca, its before arm. So that run covers what ships and is not repeated.
- Tests: the PR head's two tests (76 lines) built the page and a real list twice and checked label and buffer text that test_set_active_row covers. The revision has one fixture and two tests (38 lines) that check which row the pane shows.

## Size (C3.8, C6.4)
| PR | head on GitHub | revision |
|---|---|---|
| 365 | 4 files, 249 insertions, 10 deletions (vs its base d5aefb9); 84 changed non-test lines | 2 files, 28 insertions (vs main 364dc8a); 5 non-test lines |
| 368 | 2 files, 83 insertions, 2 deletions (vs main); 9 non-test lines | 2 files, 45 insertions, 2 deletions; 9 non-test lines |

## CI as the repository runs it (Fedora 41 image `localhost/rcdlmw2-f41-ci`, Python 3.13.9, pylint 4.2.0 with the astroid workaround, black 26.12.0; core-admin-client e0746d6f, core-qrexec af105736; log work/ci/arms-f41.log)
| tree | run-tests.sh | pylint | mypy | black -l88 |
|---|---|---|---|---|
| main 364dc8a | 446 passed, 1 skipped | 10.00 | clean | clean |
| 365 revision 59c1c944 | 447 passed, 1 skipped | 10.00 | clean | clean |
| 368 revision 26c8411b | 448 passed, 1 skipped | 10.00 | clean | clean |
Three arms (new tests only): 365 fail / pass / fail; 368 2 fail / 2 pass / 2 fail. The sibling lane's image (Python 3.15) aborts in libgtk-3 on main too (work/ci/arms.log), so it was not used for the verdict.

## Mechanical checks
- style-check --kind commit-msg: 365 0 failures 0 warnings; 368 0 failures 0 warnings (one INFO S3 "be sorted": its subject is the topic, which S3 allows).
- style-check --kind shape: 365 tree 59c1c944, 5 non-test lines, 0 warnings; 368 tree 26c8411b, 9 non-test lines, 0 warnings.

## Incident (no effect on what ships)
While backporting the 365 revision onto v4.3.26 for the live-test RPM, a resolve script broke on escaping and the conflict markers in the test file's import list were committed on that local backport branch. Fixed by amending it (053a2b60, checked: no markers, py_compile clean) before the RPM was built. The backport branch is only the source of the test RPM; it is not submitted.
