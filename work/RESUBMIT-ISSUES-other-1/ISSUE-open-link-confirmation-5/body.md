An argument that starts with a dash reaches the browser as a command-line option. With Tor Browser on Whonix-Workstation 18, `x-www-browser -CreateProfile name` made Tor Browser create that profile. That run had the confirmation dialog turned off, as the script does for the first link opened in a disposable. In a Debian container, chromium and brave-browser got `--proxy-server=...` the same way, and firefox-esr ran `--CreateProfile=...` (first fold).

Putting `--` before the argument isn't enough. Debian's chromium wrapper drops it, and firefox-esr still takes some options after it (second fold).

`xdg-open` and the Python webbrowser module in Debian 13 ([source](https://sources.debian.org/src/python3.13/3.13.5-2%2Bdeb13u5/Lib/webbrowser.py/#L168)) already refuse a leading dash. `qubes.OpenURL` accepts only http, https and ftp URLs ([source](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubes-rpc/qubes.OpenURL#L5-L15)). So this matters when something runs `x-www-browser` directly with an untrusted argument.

#6 refuses such arguments before the dialog or the browser runs. A relative file name that starts with a dash is then refused too, while an absolute path still works.

<details><summary>Debian container, unpatched open-link-confirmation with an option as the argument (excerpt)</summary>

```text
pre chromium        --proxy-server=http://127.0.0.1:8080       rc=0
      chromium-binary argv: [--show-component-extension-options] [--enable-gpu-rasterization] [--no-default-browser-check] [--disable-pings] [--media-router=0] [--disable-dev-shm-usage] [--enable-remote-extensions] [--load-extension=] [--proxy-server=http://127.0.0.1:8080]
      DIALOG type=warning title=Confirm Open
pre brave-browser   --proxy-server=http://127.0.0.1:8080       rc=0
      brave-binary argv: [--proxy-server=http://127.0.0.1:8080]
      DIALOG type=warning title=Confirm Open
pre firefox-esr     --CreateProfile=injected                   rc=0
      DIALOG type=warning title=Confirm Open
      firefox profiles.ini: contains Name=injected (option was executed)
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/Kicksecure__open-link-confirmation__issue-5/open-link-e2e.txt

</details>

<details><summary>-- in the Debian browser packages (excerpt)</summary>

```text
$ chromium -- --version
Chromium 156.0.8078.149 built on Debian GNU/Linux 13 (trixie)
[exit 0]
$ /usr/lib/chromium/chromium -- --version
[13:13:1211/091250.919676:ERROR:ui/ozone/platform/x11/ozone_platform_x11.cc:257] Missing X server or $DISPLAY
[13:13:1211/091250.919697:ERROR:ui/aura/env.cc:253] The platform failed to initialize.  Exiting.
[exit 1]
$ firefox-esr -- --version
Mozilla Firefox 153.9.0esr
[exit 0]
$ MOZ_HEADLESS=1 firefox-esr -- --CreateProfile=injected
rc=0
./.config/mozilla/firefox/profiles.ini:Name=injected
$ xdg-open --proxy-server=http://127.0.0.1:8080
xdg-open: unexpected option '--proxy-server=http://127.0.0.1:8080'
Try 'xdg-open --help' for more information.
[exit 1]
```

Full files: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/Kicksecure__open-link-confirmation__issue-5/browser-dashdash.txt, https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/Kicksecure__open-link-confirmation__issue-5/browser-dashdash-2.txt, https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/Kicksecure__open-link-confirmation__issue-5/firefox-createprofile.txt

</details>

Models used: finding by unknown, verification by Claude Opus 5.5 and Gemini 4 Carbon, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

Written with AI assistance.
