# PLAN: rework of Whonix/Whonix-Installer#5 (head 0c6ed98, base master 44fea80)

Problem: the Windows installer runs elevated and is often started from Downloads. A
VBoxManage.exe there is picked up by EnsureExePath() (FindDefaultExecutablePath() also
searches the current directory on Windows), and a cmd.exe there is run instead of the
system one, because a bare name makes CreateProcess search the caller's own directory
first. Both were shown live on Windows 11 (proof page, tracker 9ba29f7).

The open PR is one commit with three changes: (1) the two path fixes, (2) quoting the
VBoxManage path, (3) re-raising write errors in StreamSaveToFile. No maintainer comments,
no reviews. The repository has no unit tests (test.pas is a hello world; CI runs test.sh,
build-dummy.sh and ShellCheck in debian:stable).

## Code options

A. Keep the PR as is, only new body. Fails C1.6/C3.3: (2) and (3) are not part of #4
   (an unquoted full path never searches the installer's folder; the write error is a
   separate bug). A shape review would say shrink.
B. Rewrite, two commits, only the #4 fix (chosen):
   1. EnsureExePath(): accept only the current or default path; drop the
      FindDefaultExecutablePath() search and the 'where /r C:\' / 'which' fallback
      (dead: sl.Strings[0] is always Execute()'s own "Execute: ..." line, but it still
      scans the whole disk); drop the then unused FileUtil unit.
   2. System32Exe(ExeName) in whonixutils.pas (next to Execute()), used at the four
      call sites (cmd.exe x3, msiexec.exe x1): '"%SystemRoot%\System32\<name>"'.
   Drops (2) and (3); (3) becomes a tracker note.
C. Fix in Execute() instead (the owner of process creation): resolve a bare first word
   to System32. Rejected: it would parse command lines in one place for four fixed
   call sites and change behaviour for every caller, including Linux paths.
D. Run vcredist.exe/vbox.exe directly without cmd.exe. Rejected: changes how the
   payload installers run, beyond the bug; the .bat scripts still need cmd.exe.

Sub-choices in B, with the trade-off:
- Linux: removing the search also drops the PATH lookup on Linux. Linux builds end in
  'Test error.' (InstallationScript) and the default /usr/bin/VBoxManage is where the
  packages put it; an {$IFDEF} keeping it would add a second code path. Chosen: remove.
- No 'C:\Windows' fallback when SystemRoot is empty (the old PR had one): SystemRoot
  is always set for a process started from Explorer; a fallback is a defensive branch
  with no realistic trigger. Open to the critic.
- GetEnvironmentVariable('SystemRoot') instead of the Windows API GetSystemDirectory:
  no new unit or buffer code; the environment of the elevated process is the user's own.

Maintainer preference, evidence: Patrick Schleizer's own commits are tiny one-purpose
changes with short subjects ("typo", "copyright", "refactoring"; git log --author=Patrick);
the file hardcodes default paths ('C:\Program Files\Oracle\VirtualBox\VBoxManage.exe'), so
fixed paths match the code. No maintainer comment on #5 or #4 exists.

Size: master..0c6ed98 is 25+/33-; option B is 19+/34-.

## Proof

Code changes only drop hunks and the fallback, but the tree differs from the tested one,
so the end-to-end run (stock, patched, reverted, gateway start) is re-run on Windows 11
with nested VT-x when a KVM host has capacity. Now: aws3 and aws4 time out on ssh, e2e1
says CAPACITY WAIT, and the old VM disk and ISO were removed. Until then: CI-equivalent
build per commit (test.sh, build-dummy.sh, ShellCheck in debian:stable), win64 and Linux
lazbuild without new warnings. If no lab frees up, the item is queued with the existing
proof marked as covering the earlier tree, or held (judge decides).

## Text options

a. Regenerated body via prose_writer.py from FACTS.md (chosen): 2-3 visible sentences
   (what breaks, cause, the change), bold Testing spoiler with 3-5 sentences, two plain
   folds with the decisive marker lines (master) and the System32 log line (branch),
   'Fixes #4', one-sentence disclosure. Drop the old "Correction to #4" paragraph: the
   issue edit carries it, and the commit message says why the where branch goes.
b. Keep the old body and trim it. Rejected: D2.9 regenerate, don't append.
Title stays: "Run VBoxManage.exe, cmd.exe and msiexec.exe only from fixed paths [bug:low]"
(kind confirmed bug:low by the cross-family check SEC-KIND-XFAM).

## Decision after round 1 (GPT 6.3 Astra, RESPONSES.md)

Modified B: commit 1 stops the search only on Windows ({$IFNDEF WINDOWS} around
FindDefaultExecutablePath in EnsureExePath, the owner) and drops the dead where/which
fallback; commit 2 adds System32Exe next to Execute() for the four fixed call sites.
VBoxManage quoting and the StreamSaveToFile re-raise are out (tracker note). Precedent
for a focused change to EnsureExePath: b366c9c; the two-commit split is our C1.6 judgement,
not a stated maintainer rule. Limit stated: Windows no longer finds a VirtualBox or
Starter outside the default folder. Text: option a with the folds of D2.6. The revision is
queued as tested only after the Windows 11 re-run on this tree.
