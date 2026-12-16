open-link-confirmation passes its arguments to the browser as is ([line 463](https://github.com/Kicksecure/open-link-confirmation/blob/064fb33cfbbfd9559f4fcdc9e07a482280eff0c3/usr/libexec/open-link-confirmation/open-link-confirmation#L463)). The browser treats arguments starting with `-` as options, not links.

This affects only callers that pass untrusted arguments directly to open-link-confirmation or x-www-browser. On Debian 13, xdg-open and Python's webbrowser reject arguments starting with `-`. qubes.OpenURL accepts only http, https and ftp URLs. Adding `--` before `"$@"` would not be enough: Debian's chromium wrapper drops `--`, and firefox-esr still runs `--CreateProfile=...` after it.

Steps on Debian 13 with chromium and open-link-confirmation from master (064fb33c, 3:9.5-1):

1. Run `/usr/libexec/open-link-confirmation/open-link-confirmation --proxy-server=http://127.0.0.1:8080` and accept the Confirm Open dialog.
2. Run `ps -o args= -C chromium`.

Expected: the argument is refused, or reaches the browser only as a link.

Actual: `--proxy-server=http://127.0.0.1:8080` is on chromium's command line as an option.

It is brave-browser's only argument. With firefox-esr, `--CreateProfile=injected` creates a profile named `injected`. I tested all three browser packages in a Debian 13 container, not a Whonix or Kicksecure VM. I checked only the command line, not actual proxy use. Full logs: PROOF_URL

<details><summary>Decisive lines</summary>

"pre" is the unpatched script; "[...]" stands for eight default Debian chromium flags.

```
pre chromium        --proxy-server=http://127.0.0.1:8080       rc=0
      chromium-binary argv: [...] [--proxy-server=http://127.0.0.1:8080]
pre brave-browser   --proxy-server=http://127.0.0.1:8080       rc=0
      brave-binary argv: [--proxy-server=http://127.0.0.1:8080]
pre firefox-esr     --CreateProfile=injected                   rc=0
      firefox profiles.ini: contains Name=injected (option was executed)
```

Testing `--` with firefox-esr directly:

```
$ MOZ_HEADLESS=1 firefox-esr -- --CreateProfile=injected
rc=0
./.config/mozilla/firefox/profiles.ini:Name=injected
```

</details>

#6 proposes a fix.

Written with AI assistance: AI models found the bug, ran the container tests and wrote this text; nobody re-ran the steps by hand.
