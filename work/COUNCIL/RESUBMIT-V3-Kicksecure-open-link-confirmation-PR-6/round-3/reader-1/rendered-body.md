The browser receives links and file names starting with a dash as command line options. `x-www-browser` forwards its arguments unchanged. In a Whonix-Workstation qube, `x-www-browser -CreateProfile <name>` makes Tor Browser create that profile. Only direct callers of `x-www-browser` that pass an argument they don't control are affected. `xdg-open`, Python's `webbrowser` and `qubes.OpenURL` already refuse a leading `-` (#5). By default, Confirm Open shows the argument first. It is skipped when `link_confirmation_for_links=0` or for the first link opened in a disposable.

`preparation()` now refuses any argument starting with `-`. It shows a `Link Confirm Open ERROR` dialog and exits with 1. The check precedes confirmation, the TemplateVM redirect and any browser or editor launch. `--` isn't enough: Debian's `chromium` wrapper drops it, and Firefox ESR keeps parsing options after it (#5).

This also rejects relative file names starting with `-`. An absolute path such as `/home/user/-file` still works, and the error dialog says so.

[collapsed: Testing and verification]

[collapsed: Decisive lines (Qubes run, commands shortened)]

Fixes #5

Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in a Debian container, with no step checked by hand.
