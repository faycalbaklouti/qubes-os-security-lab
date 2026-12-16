Browsers read arguments starting with `-` as options rather than links or files. `open-link-confirmation`, installed as `x-www-browser`, passes arguments through unchanged. In a Whonix-Workstation qube, `x-www-browser -CreateProfile <name>` makes Tor Browser create that profile.

Only programs that call `x-www-browser` directly with an argument they don't control are affected. `xdg-open`, Python's `webbrowser` and `qubes.OpenURL` already refuse a leading `-`. By default, Confirm Open shows the argument first. It skips this prompt with `link_confirmation_for_links=0` or for the first link opened in a disposable.

For any argument starting with `-`, `preparation()` now shows a `Link Confirm Open ERROR` dialog and exits with 1 before confirmation, TemplateVM redirection or launching a browser or editor. `--` isn't enough: Debian's chromium wrapper drops it and Firefox ESR keeps parsing options after it (see #5).

This also rejects intentional browser options such as `x-www-browser --new-window <url>` and relative file names starting with `-`. The error dialog explains that absolute paths like `/home/user/-file` still work. Please check whether anything you ship calls `x-www-browser` with an option.

<details><summary><strong>Testing and verification</strong></summary>

I tested packages built from the base and this commit with Tor Browser in a throwaway Whonix-Workstation 18 qube on Qubes OS 4.3.2. With the stock package and the dialog off, `x-www-browser -CreateProfile olcv3_base` created the profile. With this commit, `-CreateProfile` created no profile either alone or after a URL. A normal URL started Tor Browser, and Confirm Open appeared by default. In a Debian container with a stand-in browser, this commit also refused `--new-window https://example.org/`, which the base passed on. I didn't test the real qvm-open-in-dvm, a Whonix-Gateway, a plain Kicksecure install or browsers other than Tor Browser. Full logs and screenshots: PROOF_URL

</details>

<details><summary>Decisive lines (Qubes run, commands shortened)</summary>

```
# stock package
$ link_confirmation_for_links=0 timeout 120 x-www-browser -CreateProfile olcv3_base; echo x-www-browser-rc=$?
x-www-browser-rc=0
$ grep -n -A 3 'Name=olcv3_base$' .../profiles.ini || echo NO_PROFILE_olcv3_base
2:Name=olcv3_base
# this commit
$ link_confirmation_for_links=0 timeout 120 x-www-browser -CreateProfile olcv3_head; echo x-www-browser-rc=$?
x-www-browser-rc=124
$ grep -n -A 3 'Name=olcv3_head$' .../profiles.ini || echo NO_PROFILE_olcv3_head
NO_PROFILE_olcv3_head
```

The refusal dialog waits for OK, so the timeout ended the second run.

</details>

<details><summary>Decisive lines (container, stand-in browser)</summary>

```
=== wt-base
--new-window https://example.org/                       rc=0 opener: argc=2 [--new-window] [https://example.org/] dialog:
=== wt-v3
--new-window https://example.org/                       rc=1 opener: NOT-CALLED dialog: DIALOG type=error title=Link Confirm Open ERROR
```

</details>

Fixes #5

Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in a Debian container, with no step checked by hand.
