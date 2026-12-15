# REV-2071-DEEPLOW: revision of freedomofpress/securedrop-workstation#2071 for deeplow's review

Result: the revision, its proof, the new PR body and the inline reply are ready, but nothing is queued. The final shape round (council round 4, one critic) asks to drop one line, and council.py allows no round after 4, so the pr-revision is held for the orchestrator. The reply describes that revision, so it waits with it. One decision unblocks both: keep the "USB drive unmounted" line (my recommendation) or drop it.

## Decision for the orchestrator

Shape round 4 (GPT 6.3 Astra, verdict "shrink", tree a5cf1f564d0a) wants the `print("USB drive unmounted")` line and its commit paragraph removed: "a separate reporting bug ... Neither [comment] requires it. No new test covers the message."

Keep it (recommended): issue #2070, which the PR fixes, names both symptoms in its title ("rejects USB drive labels containing spaces and logs unmount error on success"); legoktm asked for a PR with that patch; deeplow reviewed the whole diff and asked for two other changes; in round 3 all three critics, the same GPT 6.3 Astra included, said keep it ("The issue establishes its scope independently of the reviewer's silence"). A test of the message would pin wording; the live run shows the wrong message on main and the right one on this tree.
- If kept: copy the two drafts in `item/` to JUDGE-QUEUE/items/ (drop `.draft`), as they are. Everything they name exists, with hashes in push.md.
- If dropped: remove the line and its commit paragraph, rebuild the RPM, rerun the USBDISK and USB DISK cases on bare metal (about ten minutes with harness/step.sh), drop the unmount sentence, the table note and the regression clause from body.md (the reply needs no change), and run a new shape round; council.py needs the orchestrator's go-ahead for that.

## State and duplicate check (21:25-21:35 UTC)

- PR open, head 9f77268572f429ade6700db11b90accdf7d8682e, one commit on base b7f8edbd553f, mergeable; nothing after the review (timeline, issue comments and review comments read with the anonymous API at 21:31 UTC; the snapshot of 20:39 UTC agrees).
- Nothing of ours for #2071 in JUDGE-QUEUE items, claimed, done or held; docs/submissions.md lists the PR and #2070 as already open. R3-securedrop-workstation-2070-pr-link (held) is about issue #2070, EXP-U37-ver-sdw-usb-composite-keyboard another topic. No duplicate.
- Upstream main is c114b659 now (only securedrop_manage/main.py changed), so the revision stays on b7f8edbd.
- The brief's in_reply_to 4935089453 is deeplow's follow-up inside the thread; GitHub only accepts replies to a thread's root ("This must be the ID of a top-level review comment, not a reply to that comment. Replies to replies are not supported."), so the reply draft uses 4934868978, the same thread.

## The revision (commit 7f2ef29d88fc2235bae202196a97b55f80d5f0c2, tree a5cf1f564d0ad6edf29944f74209f4f3981983dc)

- files/securedrop-submission-key.py, copy_pub_key_to_usb(): deeplow's sketch as written (strict ASCII decode, his two SubmissionKeyException errors and his comment) right after qubes.SelectDirectory returns; the UTF-8 decode is gone; the prefix check on the unquoted path and the quoted path for the shell commands stay, comment reworded to "Quoting a path with spaces hides its /media/ or /run/media/ prefix"; the unmount message stays (see the decision).
- tests/test_submission_key.py: a `script` fixture (conftest's load_non_standard_module; copy_file_to_qube and the qvm-run unmount mocked), `test_exports_to_usb_path_with_space` (the target is one shell word, shlex.split) and `test_refuses_usb_path_outside_printable_ascii` for a UTF-8 path and an escape sequence (raises, no re-prompt, no copy, no escape character on stdout).
- Commit message in the repository's style ("Accept USB paths with spaces in submission key export", no prefix, "Fixes #2070" last); author and committer faycalbaklouti noreply; no Signed-off-by (the repository's commits carry none; never a pseudonym) and no co-author trailer. One commit replaces the PR's one commit; unsigned, for the judge to sign.
- Size: production 13 added / 4 deleted lines (the PR head had 6/4), tests 38 lines. The production diff grew by the maintainer's two checks.
- PR title changes to "Accept USB paths with spaces in submission key export [bug:low]" (commit subject plus the unchanged tag); body.md replaces the body, written from the final diff.

## Verification

- CI's commands in quay.io/fedora/fedora:41 with poetry: make lint exit 0 (ruff format, ruff check, mypy, shellcheck, zizmor, semgrep 0 findings); make test-local 293 passed, 238 skipped (main: 290 passed, 238 skipped).
- Three arms of the new tests (full pytest output in body.md and the proof): this tree 6 passed; the same tests with the script from b7f8edbd: 3 new tests fail; current main c114b659: 3 fail; the earlier head 9f77268: the 2 refusal tests fail.
- RPMs built with scripts/build-rpm.sh (rpmlint 0 errors). Builds are reproducible: the base and earlier-head script hashes match the 12 Dec proof.
- Live, bare-metal Qubes OS 4.3.2 (perf3bm, boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd, KSM off), 22:11-22:45 UTC under /root/e2e/LOCK and LOCK.display, logged in SWAP.log: RPMs of b7f8edbd, 9f77268 and this tree installed with rpm --nodeps in turn; vault's real qubes.SelectDirectory dialog (zenity 4.2.2) driven with xdotool; loop drives in vault.
  - "USB DISK": base refuses; this tree exports and unmounts.
  - "CLÉ": base writes the key to /run/media/user/CL on vault's tmpfs and reports success; this tree: "Error: selected folder path is not ASCII", nothing written.
  - folder named a\033[1;31mRED: base prints it raw and the dom0 terminal turns red; this tree: "Error: selected folder path has control characters", nothing written.
  - USBDISK and /home/user/Documents (must keep working): export and unmount, and refusal with the re-prompt, as on base; every exported key matches dom0's sd-journalist.pub.
- Not covered: drives passed through from sys-usb (loop devices stood in), the export to sd-admin.
- Cleanup on perf3bm: both packages removed (rpm -q: not installed), generated key, /usr/share/securedrop (empty, owned by no package) and vault's drives removed, vault shut down, the other lane's window moved back, screensaver and DPMS restored, locks released (22:46 UTC).

## Notes for the orchestrator

- perf2bm (the original proof's host, same boot) wasn't used: its LOCK and LOCK.display have been held since about 16:13 UTC by another lane's e541.sh, and a `qvm-start-daemon --all --watch` that it started holds the lock descriptors too, so the locks may stay held after the script ends.
- perf3bm: no qvm-start-daemon runs in the user session, and qvm-start-daemon skips every qube there because the dom0 hostname is "perf3bm" while the qubes' guivm is "dom0" ("GUI connected to dom0. Skipping."). I started qubes-guid for vault by hand (SWAP.log). Other lanes that need a GUI in a qube on perf3bm will hit this.
- council.py changed at 23:00 UTC (one critic per round, stop after round 4); my rounds 1-3 ran under the old three-critic code, round 4 and the later text rounds under the new one.

## Council record (local /srv/lanes/council/, copied to aws COUNCIL/)

| item | round | kind | critics | result |
|---|---|---|---|---|
| REV-2071-DEEPLOW | 1 | plan | GPT 6.3 Astra, Gemini 4 Neon (Gemini 4 Carbon timed out) | blocking (11), answered |
| REV-2071-DEEPLOW | 2 | patch | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | blocking (6), answered |
| REV-2071-DEEPLOW | 3 | patch | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | clean |
| REV-2071-DEEPLOW | 4 | shape, tree a5cf1f56 | GPT 6.3 Astra | blocking (1): held, see the decision |
| REV-2071-DEEPLOW-body | 1 | prose | GPT 6.3 Astra, Gemini 4 Neon (Gemini 4 Carbon failed) | blocking (5), answered |
| REV-2071-DEEPLOW-body | 2 | prose | GPT 6.3 Astra | blocking (1), answered |
| REV-2071-DEEPLOW-body | 3 | prose | GPT 6.3 Astra | clean (optional polish not applied, so body.md is the reviewed text) |
| REV-2071-DEEPLOW-reply | 1 | reply | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | blocking (2), answered |
| REV-2071-DEEPLOW-reply | 2 | reply | GPT 6.3 Astra | clean (one wording change applied) |
| REV-2071-DEEPLOW-reply | 3 | reply | Gemini 4 Neon (GPT 6.3 Astra failed after 10 s) | clean |

Every round has its SUMMARY.md and RESPONSES.md on aws COUNCIL/. body.md (sha256 a68fa67e...), reply.md (a0965bf6...) and the patch (74f50145...) are byte-identical to the inputs of their last rounds. The body and the reply are clean; only the patch's shape round is open.

## Mechanical checks and WARN answers

- style-check --kind commit-msg: 0 failures, 0 warnings.
- style-check --kind shape (base b7f8edbd, last review 19:01:38Z): 0 failures, 2 WARN same-stmt on the two `raise SubmissionKeyException(...)` lines. These are deeplow's two errors for two different failures, not a copy of one check.
- style-check --kind pr-body on body.md: 0 failures, 2 WARN. `headings` ("## Checklist") and `T6 self_reference` ("This change accounts for:") are both the repository's own PR template text, which its maintainers keep.
- style-check --kind reply on reply.md: 0 failures, 0 warnings.
- style-check --kind issue on the proof README: 0 failures, 7 WARN W11 identifier_density on lines that state hashes, paths and package names. A proof record has to give these exactly, and each of those sentences states one fact.

## Model record (from this lane's transcript out.jsonl and the council records)

- Session: all 593 assistant messages are Claude Opus 5.5: 552 through the direct Anthropic route and 41 through the ai-gateway Anthropic route after a provider error at about 23:06 UTC (the same model). Fable 5.2 was unavailable at the start (family.note), so the writer gate chose Opus 5.5. No Gemini or GPT model wrote anything in this lane.
- Patch (code and tests) and commit message: Claude Opus 5.5.
- Verification (CI commands, three arms, RPM builds, live run on bare metal): Claude Opus 5.5.
- Texts (PR body, reply, proof README, push.md, this summary): Claude Opus 5.5.
- Review: GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (council rounds above); the original head was reviewed by Claude Fable 5.2 and Gemini 4 Carbon (C1-review-fable, C2-review-carbon).
- Finding (#2070): unknown (RESUBMIT-ATTRIB/attribution.json: "finding by unknown").
- Models used line in body.md: "finding by unknown, verification by Claude Opus 5.5, patch by Claude Opus 5.5, review by Claude Fable 5.2, Gemini 4 Carbon, GPT 6.3 Astra and Gemini 4 Neon, text by Claude Opus 5.5."

## Files (aws: /srv/qubes-lab/runs/completion-20261212/REV-2071-DEEPLOW/)

- item/push.md (held note at the top), item/securedrop-workstation-2071-revision.bundle (sha256 55a306fc...; ref refs/heads/rev2071/2071 = 7f2ef29d), item/0001-Accept-USB-paths-with-spaces-in-submission-key-export.patch, item/commit-msg.txt, item/body.md, item/reply.md, item/PLAN.md, item/CONTEXT.md, item/LIVE-r3.md, item/TEXT-NOTES.md, item/notes.md.
- item/REV-2071-DEEPLOW.json.draft (kind pr-revision, target freedomofpress/securedrop-workstation#2071, branch fix/usb-mount-path-with-spaces, base main, head_commit 7f2ef29d..., tree_hash a5cf1f56..., body_file item/body.md, proof the folder below) and item/REV-2071-DEEPLOW-reply.json.draft (kind reply, in_reply_to 4934868978, planned item/reply.md, posted after the push and the body edit). Not in JUDGE-QUEUE/items/ because of the hold.
- proof-for-publish/freedomofpress__securedrop-workstation__2071-revision/ (README.md by Claude Opus 5.5, live.log, typescripts/, shots/, harness/, unit-tests/; scrubbed of lab and lane names). body.md has PROOF_URL where the README permalink goes.
