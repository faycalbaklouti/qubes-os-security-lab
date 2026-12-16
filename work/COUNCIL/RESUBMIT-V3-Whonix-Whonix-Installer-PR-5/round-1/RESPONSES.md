# Round 1 (plan) responses, author Claude Opus 5.5

Critic: openai/gpt-6.3-astra (one critic, other family). Shortstat of the draft branch
before this round: 19+/34- (option B as first written); after: 21+/28- (Linux search kept).

## BLOCKING

1. Linux discovery. Accepted, fixed in the owner (EnsureExePath). The search is now kept
   under {$IFNDEF WINDOWS} with FindDefaultExecutablePath(ExtractFileName(DefaultPath));
   only Windows stops searching. FileUtil stays in uses. The plan's "Linux builds end in
   'Test error.'" was wrong for the built-in path (Installation() falls back to
   InstallationBuildIn when the script resource lacks '#!/bin/bash'); the sentence is
   dropped. The dead 'where'/'which' fallback still goes on both systems: it never returns
   a path because Execute() puts "Execute: ..." in sl.Strings[0], so removing the 'which'
   arm changes no Linux behaviour (commit message says so). Linux nogui lazbuild of both
   commits compiles with the same messages as master.
2. Whonix-Starter detection. Accepted: in scope and stated. A Starter or VirtualBox
   installed outside the default folder and reachable only through PATH or the current
   directory is no longer found on Windows; the installer then runs its own installer
   for it. Commit 1's subject now names both ("Do not search for VBoxManage or
   Whonix-Starter on Windows"); FACTS.md carries the limit, and the Windows re-run
   checks that Starter installs and is detected (step 9/11 logs). 5e52d6f only fixed the
   msiexec call/path in main.pas, not the search.
3. Evidence. Accepted. The revision is not queued as tested until the Windows 11 run
   (stock, this tree, reverted) shows both outcomes: no planted VBoxManage.exe/cmd.exe
   runs, VirtualBox and Starter install, `list vms` and `import` succeed with the unquoted
   default path, Gateway starts. Hyper-V script path: added to the checks (Disable
   Hyper-V run from a snapshot, log shows System32 cmd.exe running DisableHyperV.bat).
   CI-equivalent builds per commit stay supporting checks only. Lab state now: aws3/aws4
   unreachable, e2e1 CAPACITY WAIT, old VM and ISO removed; recorded in SUMMARY.md.
4. Folds. Accepted: bold Testing and verification spoiler with the proof link and
   limits, then one plain fold each for master, this branch and the regression/CI run,
   decisive lines only; model record goes to the item's `models` field (pipeline writes
   the proof page table).

## NON-BLOCKING

- Title. Rejected: the title is what the PR does and keeps the tag the cross-family
  check confirmed; the three program names are what a maintainer greps in the diff, and
  renaming a live PR adds churn. "Stop searching ... on Windows" would miss cmd.exe and
  msiexec.exe, which are not searched for by our code.
- Opening sentence. Accepted for the text: FACTS.md leads with the user-visible effect
  and keeps the two mechanisms in separate sentences; "often" is gone from both commit
  messages and the code comment ("when it was started from Downloads", "for example
  Downloads").
- SystemRoot vs GetSystemDirectory. Rejected with reason: SystemRoot comes from the
  session's own environment, which a file saved in Downloads cannot change, and the
  installer already trusts that user's environment for everything else; the API needs
  the Windows unit, a buffer and an {$IFDEF} because the Hyper-V caller is compiled on
  Linux too. No C:\Windows fallback (agreed).
- Quoting. Accepted as a check, not a code change: the Windows re-run must show `list
  vms` and `import` working with the unquoted default path (the earlier stock run already
  imported both VMs that way, logs/result-base-fresh.txt). Write-error re-raise stays a
  tracker note.
- Maintainer evidence. Accepted: PLAN.md now cites b366c9c (focused EnsureExePath
  restructure) as precedent and calls the two-commit split our C1.6 judgement.
- Minimality. Accepted: PLAN.md decision explains owner and helper; final shortstat
  recorded; shape round before the body.
- Correction and disclosure. Accepted: the `where` explanation lives in commit 1's
  message; the issue edit (other lane) carries the correction; body ends with
  `Fixes #4` and the disclosure sentence added by me after the prose round.
