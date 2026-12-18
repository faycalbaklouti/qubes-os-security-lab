# open-link-confirmation#5: Firefox ESR ran an argument starting with a dash as an option, even after a double dash

The link opener passed an argument that starts with a dash on to the browser. Firefox ESR ran such an argument as an option, even after a `--`, and created a new profile. A patch that refuses these arguments stopped them for all three browsers, and normal URLs still opened.

These runs used a Debian container with the real chromium, firefox-esr and brave-browser packages, not a Whonix or Kicksecure VM. The main log is [`open-link-e2e.txt`](open-link-e2e.txt).

Issue: [Kicksecure/open-link-confirmation#5](https://github.com/Kicksecure/open-link-confirmation/issues/5), open on 18 December 2026. It now links the [v3 record](../Kicksecure__open-link-confirmation__issue-5-v3/README.md) as its evidence, and the fix is in [Kicksecure/open-link-confirmation#6](https://github.com/Kicksecure/open-link-confirmation/pull/6).

## Result

The log has three runs of the same cases. `pre` is the unpatched script. `a3` puts a double dash before the argument, and `v2` is the patch that refuses a leading dash. `pre` and `a3` share a column, because they gave the same results:

| Case | `pre` and `a3` | `v2` |
|---|---|---|
| proxy option, chromium | reached the binary | refused |
| proxy option, brave-browser | reached the binary | refused |
| profile option, firefox-esr | profile created | refused, no profile |
| Qubes options, qvm-open-in-dvm | refused | refused |
| normal URL, each tool | opened | opened |

The proxy option is `--proxy-server=...`, and the profile option is `--CreateProfile=injected`. The Qubes options are `--view-only` and `--dispvm=attacker`, and the normal URL is `https://www.whonix.org`.

For Chromium and Brave, the log records the arguments that reached the `chromium-binary` and `brave-binary` programs. In the `a3` run, the Chromium wrapper dropped the `--`, so the binary got the option alone. Only for Firefox ESR does the log show the option being executed. The Firefox ESR lines of the three runs:

```text
pre firefox-esr     --CreateProfile=injected                   rc=0
      DIALOG type=warning title=Confirm Open
      firefox profiles.ini: contains Name=injected (option was executed)
[...]
a3  firefox-esr     --CreateProfile=injected                   rc=0
      DIALOG type=warning title=Confirm Open
      firefox profiles.ini: contains Name=injected (option was executed)
[...]
v2  firefox-esr     --CreateProfile=injected                   rc=1
      DIALOG type=error title=Link Confirm Open ERROR
      firefox profiles.ini: no injected profile
```

The Brave lines of `pre` and `a3` show the added double dash:

```text
pre brave-browser   --proxy-server=http://127.0.0.1:8080       rc=0
      brave-binary argv: [--proxy-server=http://127.0.0.1:8080]
[...]
a3  brave-browser   --proxy-server=http://127.0.0.1:8080       rc=0
      brave-binary argv: [--] [--proxy-server=http://127.0.0.1:8080]
```

## How each browser treats a double dash

These commands ran in the same container, from [`browser-dashdash.txt`](browser-dashdash.txt), [`browser-dashdash-2.txt`](browser-dashdash-2.txt) and [`firefox-createprofile.txt`](firefox-createprofile.txt):

| Command | Result |
|---|---|
| `chromium -- --version` | prints the version |
| the chromium binary, `-- --version` | tries to start a window |
| `brave-browser -- --version` | tries to start a window |
| `firefox-esr -- --version` | prints the version |
| `firefox-esr -- --help \| head -2` | prints the help |
| Firefox ESR, `--screenshot` after `--` | no screenshot, exit 11 |
| Firefox ESR, `--screenshot` before `--` | screenshot written |
| Firefox ESR, `--CreateProfile` with or without `--` | profile created |
| `xdg-open` with the proxy option | refused as an unexpected option |

So the Debian `chromium` wrapper drops the `--`, and the binary itself, `/usr/lib/chromium/chromium`, doesn't read `--version` after it. Firefox ESR read `--version`, `--help` and `--CreateProfile` after `--`, but not `--screenshot`. The screenshot rows ran `firefox-esr --headless -- --screenshot=/home/u/shot.png about:blank` and `firefox-esr --headless --screenshot=/home/u/shot2.png -- about:blank`. The `xdg-open` row ran `xdg-open --proxy-server=http://127.0.0.1:8080`.

The two profile rows, from [`firefox-createprofile.txt`](firefox-createprofile.txt), with Firefox ESR in headless mode:

```text
$ MOZ_HEADLESS=1 firefox-esr --CreateProfile=injected
rc=0
./.config/mozilla/firefox/profiles.ini:Name=injected
$ MOZ_HEADLESS=1 firefox-esr -- --CreateProfile=injected
rc=0
./.config/mozilla/firefox/profiles.ini:Name=injected
```

## Not covered

- A Whonix or Kicksecure qube. The live test on Qubes-Whonix 18 is in the records of the pull request.
- Whether Chromium or Brave run the option. For them the log records only the arguments that reached each binary.

## Files

The files are unchanged copies from the test run, with no lab host names, addresses or instance IDs in them.

| File | Bytes |
|---|---|
| [`open-link-e2e.txt`](open-link-e2e.txt) | 5006 |
| [`browser-dashdash.txt`](browser-dashdash.txt) | 786 |
| [`browser-dashdash-2.txt`](browser-dashdash-2.txt) | 839 |
| [`firefox-createprofile.txt`](firefox-createprofile.txt) | 399 |

Models used: test runs by a model that no record names, publication of the logs by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
