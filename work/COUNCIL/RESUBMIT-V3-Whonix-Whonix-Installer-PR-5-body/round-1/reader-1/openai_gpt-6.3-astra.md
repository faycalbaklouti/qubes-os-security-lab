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
