Before VirtualBox is installed, the Windows installer runs VBoxManage.exe or cmd.exe from its launch folder, such as Downloads, as Administrator instead of the real program. With VBoxManage.exe there, the wizard skips installing VirtualBox but still reports "Installation of Whonix has been completed". With only cmd.exe there, the installer stops with "VirtualBox could not be installed."

If VirtualBox is missing from its default path, `EnsureExePath()` also searches the current directory on Windows. For bare cmd.exe and msiexec names, Windows searches the installer's directory first.

`EnsureExePath()` no longer searches on Windows. Elsewhere it searches only PATH. All four cmd.exe and msiexec calls now use `%SystemRoot%\System32`.

On Windows, the installer installs its own copy of VirtualBox or Whonix-Starter if the existing copy is outside its default folder.

[collapsed: Testing and verification]

[collapsed: master, VBoxManage.exe and cmd.exe stand-ins]

[collapsed: master, cmd.exe stand-in only]

[collapsed: this branch, both stand-ins]

[collapsed: normal use]

[collapsed: CI]

Fixes #4

Written with AI assistance: AI agents found the bug, wrote both commits and this text, and ran the Windows 11 tests above, which no person repeated.
