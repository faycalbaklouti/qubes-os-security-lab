`x-www-browser` passes its arguments to the browser unchanged, so an argument that starts with `-` is treated as a browser option. In a Whonix-Workstation qube, `x-www-browser -CreateProfile <name>` makes Tor Browser create that profile. This only affects a program that runs `x-www-browser` directly with an argument it doesn't control. `xdg-open`, Python's `webbrowser` and `qubes.OpenURL` already refuse a leading `-`. With default settings the Confirm Open dialog shows the argument first. That dialog is skipped when `link_confirmation_for_links=0`, and also for the first link opened in a disposable.

With this change `preparation()` refuses any argument that starts with `-`. It shows a `Link Confirm Open ERROR` dialog and exits with 1. This happens before the confirmation dialog, the TemplateVM redirect or any browser or editor runs. Adding `--` would not be enough. Debian's `chromium` wrapper drops it, and Firefox ESR keeps parsing options after it (container tests in #5).

The trade-off is that a relative file name starting with `-` is refused too. An absolute path such as `/home/user/-file` still works, and the error dialog says so.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 in a throwaway Whonix-Workstation 18 qube with Tor Browser, using packages built from the base and from this commit. With the stock package and the dialog off, `x-www-browser -CreateProfile olcv3_base` created the profile. With this commit, neither that command nor a `-CreateProfile` after a URL created one. A normal URL still starts Tor Browser, and with default settings the usual Confirm Open dialog appears. I didn't test the real qvm-open-in-dvm, a Whonix-Gateway, a plain Kicksecure install or browsers other than Tor Browser. Full logs and screenshots: PROOF_URL

</details>

<details><summary>Decisive lines</summary>

```
before: link_confirmation_for_links=0 x-www-browser -CreateProfile olcv3_base
        x-www-browser-rc=0, profiles.ini: Name=olcv3_base
after:  link_confirmation_for_links=0 x-www-browser -CreateProfile olcv3_head
        NO_PROFILE_olcv3_head
after:  x-www-browser https://check.torproject.org/ -CreateProfile olcv3_head_later
        NO_PROFILE_olcv3_head_later
```

</details>

Fixes #5
