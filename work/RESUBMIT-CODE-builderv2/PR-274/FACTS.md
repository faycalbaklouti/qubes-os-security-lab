# FACTS: QubesOS/qubes-builderv2#274, revision of 15 Dec 2026

Fact list (qubes-description-quality D1) for the prose step that writes the new PR body. Written by Claude Opus 5.5 (lane RESUBMIT-CODE-builderv2) from the final diff, the shape review and the proof logs. Placement per D1.2: V visible, F fold, P proof folder only, X leave out. Write the body again from this list (D2.9): nothing of the current body is kept, and there is no "Changes in v2" part, because nobody has reviewed the PR.

## Item

- PR: https://github.com/QubesOS/qubes-builderv2/pull/274, head branch `fix/copy-out-staging` in `faycalbaklouti/qubes-builderv2`, base `main` `12fc331b832e7384ceeba902a2af6978464857cc` (still upstream `main`, checked live at 13:3x UTC on 15 Dec).
- New head: one commit `96b935628feacd8eafaea53c746802760a5e46ba`, tree `e3435757cf79e68340a39cc7dfcee6dab0c663b4`, replacing `dc43204f47f6e94535057a897007963252c76d66`.
- Title (V): `qubes: copy out only the requested path [sec:mid]`: the commit subject plus the tag (D2.1). `qubes:` is the prefix this file's own history uses most. The tag stays `sec:mid`: the demonstrated impact is the same as when the judge set it on 12 Dec.
- No qubes-issues ticket (the PR was filed PR-only on 12 Dec), so there is no `Fixes` line.

## Security grounds (V, first lines; D4.1)

- Attacker: code running as root in the disposable that fetches one component, for example through a malicious or compromised source or download, or a bug in a tool that handles it before its signed tag is checked.
- What they control: everything that disposable sends back through the copy-out service.
- Boundary: from that disposable into the builder qube, where the copy-out lands in `artifacts/sources`, the directory that holds the checked-out sources of all components. The builder runs each stage in a disposable or container "cage" (README, first paragraph) to keep stages apart.
- Precondition: the Qubes executor for the fetch stage. The shipped `example-configs/qubes-os-r4.3.yml` uses it for every stage (`executor: type: qubes`).
- Shown: on Qubes OS 4.3.2, a git hook planted that way in another component ran during that component's next normal `qb package fetch`, after its signed tag was verified, and changed a file in its source. The extra file is outside what the tag check covers (`.git/hooks`).

## Symptom (V, sentence 1 without code names)

- A compromised fetch disposable of one component can write into the source of other components during copy-out, and that code later runs during their own builds (shown with a git hook that ran on the next fetch).

## Who hits it and when (V, one clause)

- Anyone who builds with the Qubes executor (the r4.3 example configuration does) and fetches a component whose fetch disposable gets compromised. It needs no user action beyond the next fetch of the other component.

## Cause (V, one sentence)

- `qfile-unpacker` writes every top-level entry it receives into the directory it is given, and `QubesExecutor.copy_out()` gives it the destination directory itself, which for the fetch stage is shared by all components.

## The change (V, behaviour terms)

- Copy-out now unpacks into an empty directory created inside the destination. The requested entry is moved into place only if it is the only entry that arrived; otherwise the copy-out fails with `Failed to copy-out: expected only '<name>'` and nothing the disposable sent is moved into place.
- Filesystem errors on the builder's side of this step (creating the staging directory, the final move) are reported as copy-out errors, so the executor can clean up the disposable. (F, or one clause)
- Unchanged: the older copy of the entry is still removed before the copy, missing optional files are still skipped through `no_fail_copy_out_allowed_patterns`, `dig_holes` still runs on the moved file. A rejected transfer of an optional file is skipped like a missing one (the existing handler logs it at debug level); a rejected required file fails the stage. The rejection doesn't restore an older copy. (F; don't promise a transactional replacement or that the stage always fails)

## Why this design (V only if short; else F or X)

- The check sits in `QubesExecutor.copy_out()`, which `LinuxQubesExecutor` and `WindowsQubesExecutor` share, so it covers every stage and plugin that copies out, not only fetch. (V, one clause)
- Failing instead of dropping the extra entries means nothing from a disposable that sent something unexpected is used. (V, one clause)
- The staging directory is inside the destination, so the final rename stays on one filesystem and a failed copy-out leaves nothing behind. (F or X)
- The other executors are untouched: `docker cp`/`podman cp`, the local executor and the Windows SSH executor name the copied entry on the builder's side, so they don't have this problem. (F, one sentence, or X)
- The first version of the PR also changed the container executor and added a symlink check; both are gone. (X: current state only. The prose step must not mention it.)

## Verification (V: one or two sentences with the proof link; F: one fold per run)

Lab: a Qubes OS 4.3.2 install (qubes-core-dom0 4.3.53, Xen 4.19.6) in a KVM virtual machine, Fedora 44 builder qube `work-qubesos` and disposable template `qubes-builder-dvm` set up as the README describes (`qubes-utils` 4.3.19). Nothing here depends on timing or memory; KSM was on in the KVM host. `work-qubesos` and `qubes-builder-dvm` are the README's role names, fine in excerpts.

- Tests, `./run-tests.sh tests/test_executors.py -k 'test_qubes_copy_out_extra_entry or test_qubes_copy_out_unwritable_destination'` (F; V at most "the new test fails on main and passes with the change"):

  | Tree | extra entry | unwritable destination |
  |---|---|---|
  | `main` plus the tests (`qubes.py` reverted) | FAILED `DID NOT RAISE` | PASSED |
  | the commit | PASSED | PASSED |
  | the commit without its `except OSError` branch | PASSED | FAILED `PermissionError` |

  The second test guards the error branch: it passes on `main`, where the unpacker reports the error.
- The PR's scenario through the real fetch plugin and executor (V: the one example, a line or a 2-row table; F: the full run). On stock `main` and on the reverted tree, a real verified `qb package fetch` of `app-linux-img-converter` after the compromised copy-out of `evil-comp` ends with `git status: M qvm-convert-img` and the hook's line at the end of that file. With the change, the copy-out fails with `Failed to copy-out: expected only 'evil-comp'`, `artifacts/sources` holds only `app-linux-img-converter`, and the source stays clean. Ran on tree `edddf8b4`, whose `qubes.py` is the same blob (`cc7c4fd3`) as the final tree's.
- Normal copy-outs through `LinuxQubesExecutor.run()` on `main` and with the change (same `qubes.py` blob): file over an older copy, missing `-debuginfo` file skipped, directory with an internal symlink over an older one, sibling untouched, `dig_holes`, failed copy-out over an older copy: same results. (F; V at most "same results")
- A component built through the Qubes executor with the commit (`qb package fetch init-cache prep build` of `app-linux-img-converter` for `vm-fc44`): completed on stock `main` and with the change: both exit 0 and produced `qubes-img-converter-1.2.19-1.fc44.noarch.rpm` and `.src.rpm`, no staging directory left. (F) Two earlier attempts with the change ended in a qrexec vchan timeout of the executor's post-run state query after their stages' copy-outs had completed; in this headless lab dom0, `qubes.Notifications` calls hung their qrexec connections, and with them denied both trees built cleanly. (P only, not in the PR)
- CI's `pytest` job targets on `main` plus the tests and on the commit: `main` plus the tests: 200 passed, 1 failed (the new extra-entry test, `DID NOT RAISE`); the commit: 201 passed. (F; V at most "CI's pytest targets pass")
- CI's lint jobs on `main` and on the commit (Fedora 40 container): black 26.12.0 leaves all files unchanged on both; mypy 1.15.0 prints the same single error on both, `qubesbuilder/component.py:64`, none in `executors/`; shellcheck 0.10.0 prints nothing on both. (F)
- Proof folder: PROOF_URL (V, the one link)

## Limits (at most one visible, D2.3/D2.5)

- Not tested with a Windows disposable. `WindowsQubesExecutor` inherits the same `copy_out()`; its sender sends each directory with mode 0755 and names the top-level entry after the requested path (qubes-core-agent-windows `file-sender.c`, `PathStripPath()`), so the check holds by reading. (V: the one untested case a reviewer would assume was tested)
- A copy-out whose source path is a symlink with another name now fails; on `main` it arrived under the target's name, which the caller doesn't look for. No plugin copies out such a path. (F)
- A top-level directory without write permission for its owner (mode 0555) can't be copied out any more, because moving a directory to a new parent needs that permission. On `main` it is copied once, but the next copy-out of the same name fails while removing the older copy and leaves the disposable running. No plugin copies out such a directory, and Windows disposables send every directory with mode 0755. (F)
- An unwritable destination now reports `Failed to copy-out into <dst>: Permission denied` instead of the unpacker's message; the disposable is cleaned up on both trees. (F or X)

## Models (for the `Models used:` line; from RESUBMIT-ATTRIB/attribution.json and this lane's records)

- finding: Gemini 4 Carbon (lane EXP-U13, 12 Dec).
- verification: first version Claude Opus 5.5 and Gemini 4 Neon (lane EXP-U13-ver, 12 Dec); revision Claude Opus 5.5 (this lane: lab runs, CI and lint, 15 Dec).
- patch: design and plan by Claude Fable 5.2 (this lane, 14 Dec: DECISION.md, PLAN.md); code, tests and commit message by Claude Opus 5.5 (this lane, 15 Dec; Fable 5.2 access constrained, writer gate). The first version's code (Claude Opus 5.5 and Gemini 4 Neon) is not kept; two lines of the new code read like lines in it (the `TemporaryDirectory` line the plan names, and the final `os.rename()`), typed again by Claude Opus 5.5.
- review: COUNCIL-MODELS.
- text: the prose step's model.

The line: `Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5 and Gemini 4 Neon, patch by Claude Fable 5.2 and Claude Opus 5.5, review by <council models>, text by <model>.` then `Written with AI assistance.` last.

## Placement notes for the prose step

- Reference size for this repository's merged PRs: median 12 visible words, p90 64 (guide section 6). Ours carried 244 to 535. The security grounds and one verification sentence make it longer than the median, which is fine, but nothing else visible.
- One example only: the fetch scenario as a line or a 2-row table (stock: modified by the hook; with the change: copy-out fails, source clean).
- Folds: one per run (fetch scenario, tests, normal copy-outs, build, CI pytest, lint), exact commands and complete output from the proof folder.
- Never visible: lab or host names, lane IDs, the council, the first version, KSM, internal paths. Model names only in the `Models used:` line.
