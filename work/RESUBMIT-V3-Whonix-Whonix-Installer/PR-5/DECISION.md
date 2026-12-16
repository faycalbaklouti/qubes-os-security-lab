# PR #5 decision: rewrite

PR: Whonix/Whonix-Installer#5, head `0c6ed98ba6d4843985590d9adb4cc488d253dadc` (read from the
GitHub snapshot taken 2026-12-16T05:11:57Z), base `master` `44fea807`, open, no reviews, no
comments, no labels. Fixes #4. Tag `[bug:low]` (SEC-KIND-XFAM cross-family check: stays bug).

## Why not keep

- One commit with three changes. Two are not part of #4 (C1.6, C3.3):
  - quoting the VBoxManage path: a full default path, quoted or not, never makes
    CreateProcess search the installer's folder; the stock run imported both VMs with the
    unquoted path (proof logs/result-base-fresh.txt);
  - re-raising write errors in StreamSaveToFile: a separate bug (callers' `except` blocks
    never fire), now a tracker note (TRACKER-NOTE-streamsave.md).
- It removed program discovery on Linux too, which #4 doesn't need (council round 1).
- Code origin: DEEP-ATTRIB traces 13 of the 18 added lines to Claude Opus 5.5 (session
  "Opus adversarial verify f2 Kicksecure+Whonix", ses_d97be970...), but the commit was
  made in a Gemini 4 Neon session, so the other 5 lines have no Claude record. Every
  line of the new branch was written in this lane (Claude Opus 5.5).

## Owner

- Where VBoxManage.exe and WhonixStarter.exe come from: `EnsureExePath()` in
  src/whonixutils.pas. Fix there: no search on Windows (`{$IFNDEF WINDOWS}` around
  `FindDefaultExecutablePath`), and the `where /r C:\` / `which` fallback goes (it never
  returned a path: `Execute()` writes "Execute: ..." as the first line of `sl`).
- How `cmd.exe` / `msiexec.exe` are found: `CreateProcess` inside `Execute()`, given a
  bare name by four fixed call sites in src/whonixinstaller_main.pas. One helper
  `System32Exe()` next to `Execute()` gives the full path; changing `Execute()` itself
  would mean parsing every command line for four callers (rejected in PLAN.md, option C).
- Existing helpers searched: no SystemRoot/WINDIR/System32 use in the repository before
  (grep), no path helper in whonixutils.pas besides EnsureExePath.
- Duplication (`git grep -c`): bare `'cmd.exe /c`: 3 places on base, 0 on head; bare
  `'msiexec`: 1 on base, 0 on head; `System32Exe(`: 0 on base, 4 callers in
  whonixinstaller_main.pas plus declaration and definition in whonixutils.pas on head
  (one place builds the path).

## Commits

1. `Do not search for VBoxManage or Whonix-Starter on Windows` (whonixutils.pas)
2. `Start cmd.exe and msiexec.exe from System32` (whonixutils.pas, whonixinstaller_main.pas)

No test commit: the repository has no unit tests (test.pas is a hello world; CI runs
test.sh, build-dummy.sh and ShellCheck). Each commit passes those three in a debian:stable
container built from the workflow's package list.

## Size

`git diff --shortstat master`: old head 0c6ed98 `2 files changed, 25 insertions(+), 33
deletions(-)`; new head `2 files changed, 21 insertions(+), 28 deletions(-)`.
