Fixes #5

`open-link-confirmation` is installed as `x-www-browser` and passes its arguments to the browser unchanged. An argument that starts with `-` is read as a browser option instead of being opened as a link or file. In a Whonix-Workstation qube, `x-www-browser -CreateProfile <name>` makes Tor Browser create that profile.

This only affects a program that runs `x-www-browser` directly with an argument it doesn't control. `xdg-open`, Python's `webbrowser` and `qubes.OpenURL` already refuse a leading `-`. With default settings the user first sees the argument in the Confirm Open dialog. That dialog is skipped with `link_confirmation_for_links=0` and for the first link opened in a disposable.

`preparation()` now refuses any argument that starts with `-`. It shows a `Link Confirm Open ERROR` dialog and exits with 1. This happens before the confirmation dialog, the TemplateVM redirect, or any browser or editor runs. Adding `--` instead doesn't work, because Debian's chromium wrapper drops it and Firefox ESR keeps parsing options after it (see #5).

The check also refuses browser options passed on purpose, such as `x-www-browser --new-window <url>`. It refuses relative file names that start with `-` too. An absolute path like `/home/user/-file` still works, and the error dialog says so. Please check whether anything you ship calls `x-www-browser` with an option.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on Qubes OS 4.3.2 in a throwaway Whonix-Workstation 18 qube with Tor Browser, using packages built from the base and from this commit. I set `link_confirmation_for_links=0` to skip the dialog. With the stock package, `x-www-browser -CreateProfile olcv3_base` created the profile. With this commit no profile was created, and the same was true when the option came after a URL. A normal URL still started Tor Browser, and with default settings the usual Confirm Open dialog appeared.

In a Debian trixie container with a stand-in browser, this commit refused the four cases with a `-` argument, including `--new-window https://example.org/`, with exit 1. In those cases the browser was never called. The TemplateVM redirect refused `-CreateProfile x` without calling the tool.

I didn't test the real qvm-open-in-dvm, a Whonix-Gateway, a plain Kicksecure install, or browsers other than Tor Browser. The dist-ai `open-link-confirmation-tests` pass on the base and on this commit. CI skips fork PRs, so it didn't run here.

Proof: PROOF_URL

</details>
