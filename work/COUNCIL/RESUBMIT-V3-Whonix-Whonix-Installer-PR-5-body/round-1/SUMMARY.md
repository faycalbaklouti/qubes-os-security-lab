# Council RESUBMIT-V3-Whonix-Whonix-Installer-PR-5-body, round 1 (prose, Whonix/Whonix-Installer), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 14 cuts applied, 0 not found | - | - | 40 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 40 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-Whonix-Whonix-Installer-PR-5-body/round-1/cut-body.md` (14 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "If you start it from a folder that also holds a program named VBoxManage.exe or cmd.exe, for example Downloads, it runs that program with Administrator rights in place of the real one. This only happens while VirtualBox is not installed yet." WITH "Before VirtualBox is installed, the installer runs a VBoxManage.exe or cmd.exe in its launch folder, such as Downloads, as Administrator instead of the real program."
- REPLACE "If a VBoxManage.exe is in that folder, VirtualBox never gets installed, but the wizard still ends with" WITH "With VBoxManage.exe there, the wizard skips installing VirtualBox but still reports"
- REPLACE "If only a cmd.exe is there, the installer stops with" WITH "With only cmd.exe there, the installer stops with"
- DELETE "There are two causes."
- REPLACE "When VirtualBox is not at its default path, `EnsureExePath()` falls back to `FindDefaultExecutablePath()`, and on Windows that search also looks in the current directory." WITH "When VirtualBox is missing from its default path, `EnsureExePath()` calls `FindDefaultExecutablePath()`, which also searches the current directory on Windows."
- REPLACE "The installer also starts cmd.exe and msiexec by bare name, and for a bare name Windows looks in the installer's own directory first." WITH "The installer starts cmd.exe and msiexec by bare name, so Windows searches the installer's own directory first."
- REPLACE "The first commit stops `EnsureExePath()` from searching on Windows. Other systems keep the search, because there it only uses PATH." WITH "`EnsureExePath()` no longer searches on Windows. Elsewhere it searches only PATH."
- REPLACE "The commit also removes the `where /r C:\` / `which` fallback." WITH "The `where /r C:\` / `which` fallback is gone."
- REPLACE "That fallback never found anything, because it read the "Execute: ..." line that `Execute()` adds first, but on Windows it still scanned the whole drive." WITH "It never found anything because it read the initial "Execute: ..." line from `Execute()`. On Windows it still scanned the whole drive."
- REPLACE "The second commit adds `System32Exe()`, and the four cmd.exe and msiexec calls now start the copies in `%SystemRoot%\System32`." WITH "All four cmd.exe and msiexec calls now use `System32Exe()` to start the copies in `%SystemRoot%\System32`."
- REPLACE "One limitation: on Windows, a VirtualBox or Whonix-Starter installed outside its default folder is no longer found, so the installer installs its own copy." WITH "On Windows, the installer no longer finds VirtualBox or Whonix-Starter outside its default folder and installs its own copy instead."
- REPLACE "I built installers from master and from this branch with build.sh and the payloads of the official Whonix LXQt release." WITH "I built both installers from master and this branch using build.sh and the official Whonix LXQt release payloads."
- REPLACE "Each run started from the same snapshot without VirtualBox, with stand-in programs in Downloads that log how they were started." WITH "Each run used the same snapshot without VirtualBox and stand-ins in Downloads that logged their invocation."
- REPLACE "I did not test with UAC prompts on, with a stand-in msiexec.exe, or on Windows 10." WITH "I didn't test UAC prompts, a stand-in msiexec.exe or Windows 10."

### Reader

1. The Windows installer can run an executable from Downloads as Administrator instead of the intended program. The fix restricts where the installer looks for executables, at the cost of no longer detecting installations in non-default folders.

2. Users installing Whonix on Windows without VirtualBox can run an unintended `VBoxManage.exe` or `cmd.exe` from the launch folder with administrator privileges. The wizard can report success without installing VirtualBox or stop with an installation error.

3. The installer stops searching for executables on Windows and uses explicit System32 paths for `cmd.exe` and `msiexec`. Other platforms search only `PATH`. The unused fallback search is removed.

4. Windows executable lookup can select a local executable before the intended one. Explicit paths avoid that ambiguity. The fallback never returned a usable result and still scanned the entire drive on Windows.

5. I'd check whether installing another copy when VirtualBox or Whonix-Starter already exists elsewhere is acceptable. I'd also check whether the tests distinguish the current working directory from the installer's own directory, since the description identifies two different search mechanisms.

6. I skimmed these sentences:
   - “The `where /r C:\` / `which` fallback is gone.”
   - “It never found anything because it read the initial "Execute: ..." line from `Execute()`.”
   - “On Windows it still scanned the whole drive.”

7. Yes. I'd want to see that the patched installer ignores both stand-ins during a real Windows installation and that a normal installation still works. I'd also look for coverage of existing installations outside the default folders.
