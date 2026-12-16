# RESUBMIT-V3-Whonix-Whonix-Installer: SUMMARY (16 Dec 2026, hold fix 12:05Z)

Writer model: Claude Opus 5.5 (Fable unavailable at lane start, family.note). This lane's transcript has 228 assistant
messages, all anthropic/claude-opus-5-5, with no refusal fallback.

| PR | keep or rewrite | commits | diff before and after (vs master) | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [Whonix/Whonix-Installer#5](https://github.com/Whonix/Whonix-Installer/pull/5) | rewrite (PR-5/DECISION.md) | `eba0cd7` Do not search for VBoxManage or Whonix-Starter on Windows; `728f5a2` Start cmd.exe and msiexec.exe from System32 | 25+/33- -> 21+/28- | no unit tests in the repository; CI steps (test.sh, build-dummy.sh, ShellCheck) pass on each commit in debian:stable; Linux build compiles; Windows 11 end to end on tree 0d03a08 (stock both, stock cmd only, branch both, Gateway start, branch Hyper-V) | proof-for-publish/Whonix__Whonix-Installer__5__rework/ | JUDGE-QUEUE/items/RESUBMIT-V3-Whonix-Whonix-Installer-PR-5.json (pr-revision) |

## Decision
Rewrite. The old head `0c6ed98` mixed three changes. Two of them aren't part of #4: VBoxManage quoting and the
`StreamSaveToFile` re-raise, which is now a tracker note (PR-5/TRACKER-NOTE-streamsave.md, not submitted). It also
dropped the PATH search on Linux, and it was committed in a Gemini 4 Neon session. The new branch keeps the Linux
search, removes the dead `where /r C:\` / `which` fallback, and adds one `System32Exe()` helper for the four fixed
callers. The PR head was `0c6ed98` at 2026-12-16T11:25Z; there are no reviews or comments, so no reply is owed.

## Council
- Code: round 1 plan (4 blocking, answered), round 2 patch (1 blocking, the Windows proof, now done), round 3 shape:
  ship, clean, tree `0d03a08e0d9037908a6623dad8fa44507b79d72a`. Critic GPT 6.3 Astra in all three rounds.
- Body: `RESUBMIT-V3-Whonix-Whonix-Installer-PR-5-body` round 1, cut and reader, clean.
- Hold fix (pre-judge, automatic round 1: the fold quoted a marker file name that holds an internal lane ID): plan round
  `RESUBMIT-V3-Whonix-Whonix-Installer-PR-5-holdfix` round 1 (clean, 0 blocking, 5 non-blocking points answered), then
  body round 2, cut and reader, clean. The marker line and the version line under it left the fold (the version came
  from a separate post-install check). body.md is the round 2 cut text with one word-order change, listed in that
  round's RESPONSES.md. Code, commits, tree, head and bundle are unchanged.

## End-to-end results (Windows 11 Enterprise Evaluation 10.0.26300, KVM guest with nested VT-x, UAC off)
- master, VBoxManage.exe and cmd.exe stand-ins in Downloads: the Downloads VBoxManage.exe ran elevated for `list vms` and
  `import`. VirtualBox was not installed, yet the wizard said "Installation of Whonix has been completed".
- master, cmd.exe only: the Downloads cmd.exe ran elevated for vcredist.exe and vbox.exe, then "VirtualBox could not be installed".
- branch, both stand-ins: no stand-in ran. System32 cmd.exe and the real VBoxManage were used, and VirtualBox 7.2.6, both
  VMs and Whonix-Starter were installed. The Gateway starts (`VMState="running"`). The Hyper-V disable option completes.
- The reverted case is master's tree. The VM, its disk, the payloads and the installers are deleted. KSM state of the
  host was not checked; no timing claim depends on it.

## Models for each step (also in the item's models field)
- finding: Gemini 4 Carbon (attribution.json, inherited from #4)
- verification: Claude Opus 5.5 (this lane, 16 Dec); earlier proof of the old head by Claude Opus 5.5 (lane L7b)
- code: Claude Opus 5.5 (this lane; every line rewritten)
- review: GPT 6.3 Astra (plan, patch, shape, body rounds 1 and 2, hold-fix plan round); earlier judge JQ20-L7b Claude Opus 5.5
- text: Claude Opus 5.5 (prose_writer.py, writer.log model=claude-opus-5-5), cuts by GPT 6.3 Astra, edits after the cut
  and the disclosure sentence by Claude Opus 5.5
- kind judgement: [bug:low] kept (SEC-KIND-XFAM, Claude Opus 5.5)

## Style check
- Commit messages: 0 FAIL, 0 WARN. Shape: 0 FAIL, 0 WARN (the checker counts no Pascal lines; the real size is 21+/28-).
- body.md (--kind pr-body, unchanged title): 0 FAIL, 0 WARN after the hold fix. The round 2 cut text had one WARN (T1, condition first); the word-order change answers it.
- Proof README (--kind issue): 0 FAIL, 6 WARN, each kept on purpose. The lead names VBoxManage.exe, cmd.exe and master
  because the page is about those files (lead, W11). "elevated" is the Windows term for the token state the stand-in
  records (W5, twice). The hash file names tell the reader where to look (W11). The semicolon in the wizard-steps item
  separates the named steps (S6).

## For the orchestrator
- Publish proof-for-publish/Whonix__Whonix-Installer__5__rework/ (every file passes the tracker's check-ignore) and
  replace PROOF_URL in body.md.
- Whonix-Installer's merged PRs have empty bodies, so the writer's examples were Whonix/onion-grater #10, #11 and #13.
  Whonix's PR template checklist ("Legal agreements accepted") is left out: ticking it is the account owner's statement.
- The held issue-edit for #4 still links the old proof folder; push.md step 7 says how to repoint it.
- Harness notes for the next Windows run on a loaded host: open Downloads with a scheduled task
  (`explorer.exe /select,...`), click the row's Size column (not the name, which starts a rename), then press Enter.
  Kill lane processes by working directory, never with `pkill -f` inside an ssh command string, which kills that
  shell first.
