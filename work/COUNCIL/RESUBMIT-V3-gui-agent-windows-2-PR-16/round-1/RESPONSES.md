# Responses, RESUBMIT-V3-gui-agent-windows-2-PR-16 round 1 (plan)

Written by Claude Opus 5.5 (lane RESUBMIT-V3-gui-agent-windows-2), 16 Dec 2026. Critic: GPT 6.3 Astra (the only critic of the round). `git diff --shortstat e32cf3a0` before and after the round: 1 file changed, 6 insertions(+) (no change).

## BLOCKING

1. Wine harness is not enough; EWDK build and a live Windows qube are required. Accepted, fixed with a new run (no code change). This lane builds master (tree 3b6ae519) and the PR tree 28c40f81 in Release with the EWDK through qubes-builderv2's local build script (MSVC `/W4 /WX`) on the lab's build VM. It then runs the scenario in a throwaway Windows 11 qube with stock Qubes Windows Tools 4.3.0 on bare-metal Qubes OS 4.3.2, in three arms: stock agent, this PR's build, and the master build (the PR reverted). The GUI daemon is a test build of qubes-guid with a three-line hook that sends F12 as keycode 0x41414141, since the stock daemon never sends a keycode above 255. Windows 10 and fullscreen versus seamless are not both run: one Windows 11 qube, in the mode its snapshot has. That is stated in the body as untested scope. The Wine harness stays as supporting evidence on the proof page.

2. Regression checks must be observable. Accepted. Each arm types text before and after the bad key, then turns CapsLock on, types `caps` and turns it off again. The arm records Notepad's text through UI Automation, three full-screen screenshots, the agent log (crashes, restarts and the new warning) and whether the GUI daemon is still running. On stock, the expected result is a crash and a restart. With the PR, the key is ignored and the typing after it arrives. The last in-range table entry (0xff) is covered in the harness, which runs the real functions. Ctrl+Shift+Del isn't run live, because a SAS on a test qube's secure desktop would disturb the run. Its code is unchanged for valid keycodes, and the body lists it as not run. Whether a rejected message leaves the CapsLock state alone can't be told apart live: the next valid key synchronizes CapsLock anyway. The diff shows that the return comes before the CapsLock sync, and the body says it wasn't observed.

3. Folds and disclosure. Partly accepted. The bold Testing and verification fold comes first. Below it go plain folds with the decisive lines of the stock run, the PR run and the reverted run, each with its regression result, plus the build result. The full logs and screenshots go on the proof page, linked. Screenshots are not embedded: the user-visible result is a crash and restart against continued typing, which the log lines and Notepad's text show more clearly than a picture. The proof page carries them. The body ends with one `Written with AI assistance: ...` sentence built from the records, and unknown authorship stays `unknown` in the item's `models` field. The proof page's model table is written by the pipeline, not by this lane (brief).

## NON-BLOCKING

- C1 versus C2 and C3: agreed, C1 kept (tree 28c40f81, written again in this session).
- M2 and the approval: accepted. The item notes say the force-push may dismiss omeg's approval, the tree stays the one he approved, and the judge checks the head and the review history before pushing. M2 is recorded as a submission requirement, not a maintainer preference.
- Commit subject: accepted in part. The subject is written by prose_writer from FACTS.md, with the guide's commit section as the reference (most subjects unprefixed and capitalized). "Ignore keycodes outside the keymap" is passed on as a candidate.
- Commit body: accepted. FACTS.md asks for at most two identifiers per sentence. The body must say what was wrong and why the check sits before any other processing.
- Visible explanation: accepted. FACTS.md starts from what breaks ("an out-of-range keycode from the GUI daemon makes the Windows GUI agent read past its keymap tables"), and the observed results go only into the fold. `[bug:low]` kept.
- T1 versus T2: agreed. Short visible text, as in PR #14, and no Fixes line, because no issue exists.

Choice recorded in PLAN.md: C1, M2, revised T1, live run added.
