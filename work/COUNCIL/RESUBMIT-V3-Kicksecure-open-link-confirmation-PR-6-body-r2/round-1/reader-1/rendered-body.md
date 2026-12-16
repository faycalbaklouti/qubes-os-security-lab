Browsers read arguments starting with `-` as options rather than links or files. `open-link-confirmation`, installed as `x-www-browser`, passes arguments through unchanged. In a Whonix-Workstation qube, `x-www-browser -CreateProfile <name>` makes Tor Browser create that profile.

Only programs that call `x-www-browser` directly with an argument they don't control are affected. `xdg-open`, Python's `webbrowser` and `qubes.OpenURL` already refuse a leading `-`. By default, Confirm Open shows the argument first. It skips this prompt with `link_confirmation_for_links=0` or for the first link opened in a disposable.

For any argument starting with `-`, `preparation()` now shows a `Link Confirm Open ERROR` dialog and exits with 1 before confirmation, TemplateVM redirection or launching a browser or editor. `--` isn't enough: Debian's chromium wrapper drops it and Firefox ESR keeps parsing options after it (see #5).

This also rejects intentional browser options such as `x-www-browser --new-window <url>` and relative file names starting with `-`. The error dialog explains that absolute paths like `/home/user/-file` still work. Please check whether anything you ship calls `x-www-browser` with an option.

[collapsed: Testing and verification]

[collapsed: Decisive lines (Qubes run, commands shortened)]

[collapsed: Decisive lines (container, stand-in browser)]

Fixes #5

Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in a Debian container, with no step checked by hand.
