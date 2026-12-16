1. The Windows installer can run an executable from Downloads as Administrator instead of the intended program. The fix removes the executable searches that allow this and changes how the installer handles existing installations in nonstandard locations.

2. Windows users who launch the installer from a folder containing a stray or malicious `VBoxManage.exe` or `cmd.exe` can run that file with administrator privileges. The wizard can report success without installing VirtualBox or stop with an installation error.

3. `EnsureExePath()` stops searching on Windows and searches only `PATH` elsewhere. All four `cmd.exe` and `msiexec` calls use `%SystemRoot%\System32`. On Windows, the installer installs its own copy of VirtualBox or Whonix-Starter if the existing copy is outside the default folder.

4. The current searches let files in the current directory or the installer's directory take precedence over the intended programs. Explicit paths avoid that ambiguity.

5. Is installing another copy over an existing nonstandard installation intentional? I'd check what happens to that installation and whether subsequent upgrades still work. I'd also check that the tests distinguish the current directory from the installer's directory and cover `msiexec`.

6. I would have skimmed these sentences:
   - “Elsewhere it searches only PATH.”
   - “Written with AI assistance: AI agents found the bug, wrote both commits and this text, and ran the Windows 11 tests above, which no person repeated.”

7. Yes. I want to see whether the patched installer completed a real installation without running either stand-in, and whether the normal-use tests covered existing installations outside the default folders.
