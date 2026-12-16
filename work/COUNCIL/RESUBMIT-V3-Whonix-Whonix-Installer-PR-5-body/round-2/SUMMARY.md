# Council RESUBMIT-V3-Whonix-Whonix-Installer-PR-5-body, round 2 (prose, Whonix/Whonix-Installer), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 37 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-Whonix-Whonix-Installer-PR-5-body/round-2/cut-body.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The Windows installer runs as Administrator. Before VirtualBox is installed, the installer runs a VBoxManage.exe or cmd.exe in its launch folder, such as Downloads, as Administrator instead of the real program." WITH "Before VirtualBox is installed, the Windows installer runs VBoxManage.exe or cmd.exe from its launch folder, such as Downloads, as Administrator instead of the real program."
- REPLACE "When VirtualBox is missing from its default path, `EnsureExePath()` calls `FindDefaultExecutablePath()`, which also searches the current directory on Windows." WITH "If VirtualBox is missing from its default path, `EnsureExePath()` also searches the current directory on Windows."
- REPLACE "The installer starts cmd.exe and msiexec by bare name, so Windows searches the installer's own directory first." WITH "For bare cmd.exe and msiexec names, Windows searches the installer's directory first."
- REPLACE "All four cmd.exe and msiexec calls now use `System32Exe()` to start the copies in `%SystemRoot%\System32`." WITH "All four cmd.exe and msiexec calls now use `%SystemRoot%\System32`."
- REPLACE "On Windows, the installer no longer finds VirtualBox or Whonix-Starter outside its default folder and installs its own copy instead." WITH "On Windows, the installer installs its own copy of VirtualBox or Whonix-Starter if the existing copy is outside its default folder."
- REPLACE "I built both installers from master and this branch using build.sh and the official Whonix LXQt release payloads." WITH "I built master and this branch with build.sh and the official Whonix LXQt release payloads."
- REPLACE "I started the installer from Downloads in Explorer and clicked through the wizard." WITH "I ran the wizard from Downloads in Explorer."

### Reader

1. The Windows installer can run an executable from Downloads as Administrator instead of the intended program. The fix removes the executable searches that allow this and changes how the installer handles existing installations in nonstandard locations.

2. Windows users who launch the installer from a folder containing a stray or malicious `VBoxManage.exe` or `cmd.exe` can run that file with administrator privileges. The wizard can report success without installing VirtualBox or stop with an installation error.

3. `EnsureExePath()` stops searching on Windows and searches only `PATH` elsewhere. All four `cmd.exe` and `msiexec` calls use `%SystemRoot%\System32`. On Windows, the installer installs its own copy of VirtualBox or Whonix-Starter if the existing copy is outside the default folder.

4. The current searches let files in the current directory or the installer's directory take precedence over the intended programs. Explicit paths avoid that ambiguity.

5. Is installing another copy over an existing nonstandard installation intentional? I'd check what happens to that installation and whether subsequent upgrades still work. I'd also check that the tests distinguish the current directory from the installer's directory and cover `msiexec`.

6. I would have skimmed these sentences:
   - “Elsewhere it searches only PATH.”
   - “Written with AI assistance: AI agents found the bug, wrote both commits and this text, and ran the Windows 11 tests above, which no person repeated.”

7. Yes. I want to see whether the patched installer completed a real installation without running either stand-in, and whether the normal-use tests covered existing installations outside the default folders.
