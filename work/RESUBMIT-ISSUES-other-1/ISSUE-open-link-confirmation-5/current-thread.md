# Live thread as read from the GitHub snapshot (taken 2026-12-15T13:08Z)

URL: https://github.com/Kicksecure/open-link-confirmation/issues/5
Title: Arguments starting with '-' are passed as browser command-line options [bug:low]
State: OPEN
Linked items: [{"source":{"url":"https://github.com/Kicksecure/open-link-confirmation/pull/6","state":"OPEN"}}]

## Current body (verbatim)

`open-link-confirmation` (`064fb33c`) passes user-supplied link arguments straight to the selected browser without rejecting leading `-` arguments. Note that `--` alone does not protect Debian `chromium` (whose wrapper strips `--`) or `firefox-esr` (which still parses options like `--CreateProfile=...` after `--`); rejecting arguments starting with `-` upfront blocks option injection across all three browsers while keeping `--` for Qubes tools.

Note: `xdg-open`, Python 3.13 `webbrowser`, and `qubes.OpenURL` already reject leading `-`, so this matters only when `open-link-confirmation` is invoked directly with an untrusted argument. Tested end-to-end against real Debian `chromium`, `firefox-esr`, and `brave-browser` packages (trade-off: relative local filenames starting with `-` are rejected; absolute paths still work):
- [45-kicksecure-open-link-confirmation-option-injection-v2.diff](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f3f90a5/patches/verified/ecosystem-xenstored-20261211/45-kicksecure-open-link-confirmation-option-injection-v2.diff)

Full output of the tests mentioned above (verbatim; only lab host names removed):

<details><summary>Real browsers, before and after</summary>

Debian container with the real chromium, firefox-esr and brave-browser packages; not a Whonix or Kicksecure VM.

```text
===== open-link-confirmation: pre
pre chromium        --proxy-server=http://127.0.0.1:8080       rc=0
      chromium-binary argv: [--show-component-extension-options] [--enable-gpu-rasterization] [--no-default-browser-check] [--disable-pings] [--media-router=0] [--disable-dev-shm-usage] [--enable-remote-extensions] [--load-extension=] [--proxy-server=http://127.0.0.1:8080]
      DIALOG type=warning title=Confirm Open
pre chromium        https://www.whonix.org                     rc=0
      chromium-binary argv: [--show-component-extension-options] [--enable-gpu-rasterization] [--no-default-browser-check] [--disable-pings] [--media-router=0] [--disable-dev-shm-usage] [--enable-remote-extensions] [--load-extension=] [https://www.whonix.org]
      DIALOG type=warning title=Confirm Open
pre brave-browser   --proxy-server=http://127.0.0.1:8080       rc=0
      brave-binary argv: [--proxy-server=http://127.0.0.1:8080]
      DIALOG type=warning title=Confirm Open
pre brave-browser   https://www.whonix.org                     rc=0
      brave-binary argv: [https://www.whonix.org]
      DIALOG type=warning title=Confirm Open
pre firefox-esr     --CreateProfile=injected                   rc=0
      DIALOG type=warning title=Confirm Open
      firefox profiles.ini: contains Name=injected (option was executed)
pre qvm-open-in-dvm --view-only                                rc=1
      DIALOG type=error title=Link Confirm Open ERROR
pre qvm-open-in-dvm --dispvm=attacker                          rc=1
      DIALOG type=error title=Link Confirm Open ERROR
pre qvm-open-in-dvm https://www.whonix.org                     rc=0
      qrexec-client-vm argv: [--] [@dispvm] [qubes.OpenURL] [/bin/sh] [-c] [printf %s\\n "$1"; exec cat >/dev/null] [sh] [https://www.whonix.org]
===== open-link-confirmation: a3
a3  chromium        --proxy-server=http://127.0.0.1:8080       rc=0
      chromium-binary argv: [--show-component-extension-options] [--enable-gpu-rasterization] [--no-default-browser-check] [--disable-pings] [--media-router=0] [--disable-dev-shm-usage] [--enable-remote-extensions] [--load-extension=] [--proxy-server=http://127.0.0.1:8080]
      DIALOG type=warning title=Confirm Open
a3  chromium        https://www.whonix.org                     rc=0
      chromium-binary argv: [--show-component-extension-options] [--enable-gpu-rasterization] [--no-default-browser-check] [--disable-pings] [--media-router=0] [--disable-dev-shm-usage] [--enable-remote-extensions] [--load-extension=] [https://www.whonix.org]
      DIALOG type=warning title=Confirm Open
a3  brave-browser   --proxy-server=http://127.0.0.1:8080       rc=0
      brave-binary argv: [--] [--proxy-server=http://127.0.0.1:8080]
      DIALOG type=warning title=Confirm Open
a3  brave-browser   https://www.whonix.org                     rc=0
      brave-binary argv: [--] [https://www.whonix.org]
      DIALOG type=warning title=Confirm Open
a3  firefox-esr     --CreateProfile=injected                   rc=0
      DIALOG type=warning title=Confirm Open
      firefox profiles.ini: contains Name=injected (option was executed)
a3  qvm-open-in-dvm --view-only                                rc=1
      DIALOG type=error title=Link Confirm Open ERROR
a3  qvm-open-in-dvm --dispvm=attacker                          rc=1
      DIALOG type=error title=Link Confirm Open ERROR
a3  qvm-open-in-dvm https://www.whonix.org                     rc=0
      qrexec-client-vm argv: [--] [@dispvm] [qubes.OpenURL] [/bin/sh] [-c] [printf %s\\n "$1"; exec cat >/dev/null] [sh] [https://www.whonix.org]
===== open-link-confirmation: v2
v2  chromium        --proxy-server=http://127.0.0.1:8080       rc=1
      DIALOG type=error title=Link Confirm Open ERROR
v2  chromium        https://www.whonix.org                     rc=0
      chromium-binary argv: [--show-component-extension-options] [--enable-gpu-rasterization] [--no-default-browser-check] [--disable-pings] [--media-router=0] [--disable-dev-shm-usage] [--enable-remote-extensions] [--load-extension=] [https://www.whonix.org]
      DIALOG type=warning title=Confirm Open
v2  brave-browser   --proxy-server=http://127.0.0.1:8080       rc=1
      DIALOG type=error title=Link Confirm Open ERROR
v2  brave-browser   https://www.whonix.org                     rc=0
      brave-binary argv: [https://www.whonix.org]
      DIALOG type=warning title=Confirm Open
v2  firefox-esr     --CreateProfile=injected                   rc=1
      DIALOG type=error title=Link Confirm Open ERROR
      firefox profiles.ini: no injected profile
v2  qvm-open-in-dvm --view-only                                rc=1
      DIALOG type=error title=Link Confirm Open ERROR
v2  qvm-open-in-dvm --dispvm=attacker                          rc=1
      DIALOG type=error title=Link Confirm Open ERROR
v2  qvm-open-in-dvm https://www.whonix.org                     rc=0
      qrexec-client-vm argv: [--] [@dispvm] [qubes.OpenURL] [/bin/sh] [-c] [printf %s\\n "$1"; exec cat >/dev/null] [sh] [https://www.whonix.org]
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/Kicksecure__open-link-confirmation__issue-5/open-link-e2e.txt

</details>

<details><summary>-- handling in the Debian browser wrappers</summary>

```text
$ chromium --version
Chromium 156.0.8078.149 built on Debian GNU/Linux 13 (trixie)
[exit 0]
$ chromium -- --version
Chromium 156.0.8078.149 built on Debian GNU/Linux 13 (trixie)
[exit 0]
$ brave-browser --version
Brave Browser 159.1.101.63 
[exit 0]
$ brave-browser -- --version
[73:73:1211/091239.286537:ERROR:ui/ozone/platform/x11/ozone_platform_x11.cc:259] Missing X server or $DISPLAY
[73:73:1211/091239.286769:ERROR:ui/aura/env.cc:262] The platform failed to initialize.  Exiting.
[exit 0]
$ firefox-esr --version
Mozilla Firefox 153.9.0esr
[exit 0]
$ firefox-esr -- --version
Mozilla Firefox 153.9.0esr
[exit 0]
$ xdg-open --proxy-server=http://127.0.0.1:8080
xdg-open: unexpected option '--proxy-server=http://127.0.0.1:8080'
Try 'xdg-open --help' for more information.
[exit 1]
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/Kicksecure__open-link-confirmation__issue-5/browser-dashdash.txt

</details>

<details><summary>firefox-esr --CreateProfile after --</summary>

```text
$ MOZ_HEADLESS=1 firefox-esr --CreateProfile=injected
rc=0
./.config/mozilla/firefox/profiles.ini:Name=injected
$ MOZ_HEADLESS=1 firefox-esr -- --CreateProfile=injected
rc=0
./.config/mozilla/firefox/profiles.ini:Name=injected
$ MOZ_HEADLESS=1 firefox-esr -- https://example.invalid/
rc=124
./.config/mozilla/firefox/profiles.ini:Name=default
./.config/mozilla/firefox/profiles.ini:Name=default-esr
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/Kicksecure__open-link-confirmation__issue-5/firefox-createprofile.txt

</details>

Written with AI assistance.


## Comments

(none)
