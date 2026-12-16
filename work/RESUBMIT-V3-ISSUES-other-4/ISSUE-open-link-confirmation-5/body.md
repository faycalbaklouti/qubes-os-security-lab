open-link-confirmation passes arguments unchanged to the browser ([line 463](https://github.com/Kicksecure/open-link-confirmation/blob/064fb33cfbbfd9559f4fcdc9e07a482280eff0c3/usr/libexec/open-link-confirmation/open-link-confirmation#L463)). The browser treats arguments starting with `-` as options, not links.

Only callers passing untrusted arguments directly to open-link-confirmation or x-www-browser are affected. On Debian 13, xdg-open and Python's webbrowser reject arguments starting with `-`. qubes.OpenURL accepts only http, https and ftp URLs. Adding `--` before `"$@"` would not be enough: Debian's chromium wrapper drops `--`, and firefox-esr still runs `--CreateProfile=...` after it.

Steps on Debian 13 with chromium and open-link-confirmation from master (064fb33c, 3:9.5-1):

1. Run `/usr/libexec/open-link-confirmation/open-link-confirmation --proxy-server=http://127.0.0.1:8080` and accept the Confirm Open dialog.
2. Run `ps -o args= -C chromium`.

Expected: reject the argument or pass it only as a link.

Actual: the argument appears on chromium's command line as an option.

With firefox-esr, `--CreateProfile=injected` creates a profile named `injected`. I tested all three packages in a Debian 13 container, not a Whonix or Kicksecure VM. I checked the command line, not proxy use. Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5661a1b9de820026317f7b75be62edc6cf2b0e4e/proofs/Kicksecure__open-link-confirmation__issue-5-v3/README.md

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

firefox-esr with `--`:

```
$ MOZ_HEADLESS=1 firefox-esr -- --CreateProfile=injected
rc=0
./.config/mozilla/firefox/profiles.ini:Name=injected
```

</details>

#6 proposes a fix: open-link-confirmation then refuses any argument that starts with `-` before the dialog and the browser run.

Written with AI assistance: AI models found the bug, ran the container tests and wrote this text; nobody re-ran the steps by hand.
