The Windows installer runs as Administrator. Before VirtualBox is installed, the installer runs a VBoxManage.exe or cmd.exe in its launch folder, such as Downloads, as Administrator instead of the real program. With VBoxManage.exe there, the wizard skips installing VirtualBox but still reports "Installation of Whonix has been completed". With only cmd.exe there, the installer stops with "VirtualBox could not be installed."

 When VirtualBox is missing from its default path, `EnsureExePath()` calls `FindDefaultExecutablePath()`, which also searches the current directory on Windows. The installer starts cmd.exe and msiexec by bare name, so Windows searches the installer's own directory first.

`EnsureExePath()` no longer searches on Windows. Elsewhere it searches only PATH. The `where /r C:\` / `which` fallback is gone. It never found anything because it read the initial "Execute: ..." line from `Execute()`. On Windows it still scanned the whole drive. All four cmd.exe and msiexec calls now use `System32Exe()` to start the copies in `%SystemRoot%\System32`.

On Windows, the installer no longer finds VirtualBox or Whonix-Starter outside its default folder and installs its own copy instead.

[collapsed: Testing and verification]

[collapsed: master, VBoxManage.exe and cmd.exe stand-ins]

[collapsed: master, cmd.exe stand-in only]

[collapsed: this branch, both stand-ins]

[collapsed: normal use]

[collapsed: CI]

Fixes #4
