`open-link-confirmation` hands the link or file argument straight to the browser, so an argument like `-CreateProfile name` is taken as a browser option: with the base package, Tor Browser created that profile. Adding `--` isn't enough, because Debian's `chromium` wrapper drops it and `firefox-esr` still parses options after it (Debian container tests with real `chromium`, `firefox-esr` and `brave-browser` are in #5). This PR refuses any argument that starts with `-` before the confirmation dialog or the browser runs, showing a `Link Confirm Open ERROR` dialog and exiting with 1. In a TemplateVM it also passes `--` to `qvm-open-in-dvm`, which accepts it (`Usage: qvm-open-in-dvm [--view-only] [--] filename`).

`xdg-open`, Python's `webbrowser` and `qubes.OpenURL` already refuse a leading `-` (see #5), so this matters when something runs `x-www-browser` directly with an untrusted argument. The base run turned the dialog off with `link_confirmation_for_links=0`; the script does the same for the first link opened in a disposable. Trade-off: a relative file name starting with `-` is now refused; an absolute path still works.

Fixes #5

Key lines from the live runs (full traces below):

```text
# base 064fb33c, dialog off: link_confirmation_for_links=0 x-www-browser -CreateProfile l5inject_base
skip-confirm-rc=0
# Tor Browser's profiles.ini afterwards
1-[Profile1]
2:Name=l5inject_base
3-IsRelative=1
4:Path=tasnlvrf.l5inject_base
# head 8342bc55, same command with l5inject_head
skip-confirm-rc=1
NO_INJECTED_PROFILE
```

With this PR the same kind of argument gets this dialog instead (head build, full-screen capture of dom0's display):

![Link Confirm Open ERROR dialog refusing -CreateProfile l5inject_head](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/e5bb7af4732d7931e29bf5426f3be481bb4b2ce3/proofs/Kicksecure__open-link-confirmation__6/screens/olc6-head-1-option-dialog.png)

Tested on Qubes OS 4.3.2 in a nested KVM lab (KSM on at the outer host; functional and GUI checks only). `open-link-confirmation` `3:9.5-1` `.deb` packages built from base `064fb33c` and this PR's head `8342bc55` were installed in a `whonix-workstation-18` clone (Debian 13.5, `helper-scripts` `3:55.8-1`) with Tor Browser as the browser. On the head build, opening `https://check.torproject.org/` through `x-www-browser` still showed the usual `Confirm Open` dialog and started Tor Browser with that URL. `bash -n` and `shellcheck -S error` pass on the changed script.

Not tested: the base build's GUI path with the dialog on. That clone still had `msgcollector` `3:17.3-1`, which has no `generic_gui_message.py`, so that step only logged `No such file or directory` (exit 127); the head runs had `msgcollector` `3:18.2-1`. The TemplateVM step used a stand-in script for `qvm-open-in-dvm`; it got the normal URL (exit 0), but the log doesn't record its arguments.

Full end-to-end record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e5bb7af4732d7931e29bf5426f3be481bb4b2ce3/proofs/Kicksecure__open-link-confirmation__6/README.md

Full traces of the runs above (verbatim; lab host names removed):

<details><summary>Before: base 064fb33c DEB, -CreateProfile reaches Tor Browser (dialog off)</summary>

```text
=== Kicksecure/open-link-confirmation#6 (base) 2026-12-13T01:33:42Z ===
dom0 boot_id: 4d6f005e-c18b-4773-b40e-82a531d9513a
PR head SHA: 8342bc5541e3d5b89f6940d4abe7a580aac7bc37 (base: 064fb33cfbbfd9559f4fcdc9e07a482280eff0c3)
6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
[test-ws:root]$ dpkg -l open-link-confirmation helper-scripts msgcollector; sha256sum /usr/libexec/open-link-confirmation/open-link-confirmation; readlink -f /usr/bin/x-www-browser
Desired=Unknown/Install/Remove/Purge/Hold
| Status=Not/Inst/Conf-files/Unpacked/halF-conf/Half-inst/trig-aWait/Trig-pend
|/ Err?=(none)/Reinst-required (Status,Err: uppercase=bad)
||/ Name                   Version      Architecture Description
+++-======================-============-============-=================================================
ii  helper-scripts         3:55.8-1     all          Helper scripts useful for Linux Distributions
ii  msgcollector           3:17.3-1     all          Command Line Interface Messages Toolkit Library
ii  open-link-confirmation 3:9.5-1      all          confirmation dialog before opening links or files
8fe2ef95634428be94187dbbfdc05dee21ab1c17f56118ceb6d4edf470ab5587  /usr/libexec/open-link-confirmation/open-link-confirmation
/usr/libexec/open-link-confirmation/open-link-confirmation
[rc=0]
[test-ws:user]$ rm -rf ~/.tb/tor-browser/Browser/TorBrowser/Data/Browser/*l5inject* 2>/dev/null || true; sed -i "/l5inject/,+4d" ~/.tb/tor-browser/Browser/TorBrowser/Data/Browser/profiles.ini 2>/dev/null || true
[rc=0]
--- Step A (GUI on dom0 :0): invoking /usr/bin/x-www-browser -CreateProfile l5inject_base ---
-rw-r--r-- 1 root root 39K Dec 13 01:33 /root/e2e/screens/olc6-base-1-option-dialog.png
[test-ws:user]$ pkill -f generic_gui_message.py || true
[rc=0]
[test-ws:user]$ echo gui-rc=$(cat /tmp/olc-gui-base.rc 2>/dev/null); cat /tmp/olc-gui-base.out 2>/dev/null
gui-rc=127
/usr/bin/x-www-browser: line 443: /usr/libexec/msgcollector/generic_gui_message.py: No such file or directory
/usr/bin/x-www-browser: line 70: /usr/libexec/msgcollector/br_add.py: No such file or directory
/usr/bin/x-www-browser: line 70: /usr/libexec/msgcollector/br_add.py: No such file or directory
[rc=0]
--- Step B (confirmation skipped as on first DispVM run / link_confirmation_for_links=0): /usr/bin/x-www-browser -CreateProfile l5inject_base ---
[test-ws:user]$ DISPLAY=:0 link_confirmation_for_links=0 timeout 90 /usr/bin/x-www-browser -CreateProfile l5inject_base; echo skip-confirm-rc=$?
skip-confirm-rc=0
[rc=0]
--- Checking Tor Browser profiles.ini for injected profile l5inject_base:
[test-ws:user]$ grep -n -C 2 'l5inject_base' ~/.tb/tor-browser/Browser/TorBrowser/Data/Browser/profiles.ini 2>&1 || echo 'NO_INJECTED_PROFILE'; ls -d ~/.tb/tor-browser/Browser/TorBrowser/Data/Browser/*l5inject_base* 2>&1 || true
1-[Profile1]
2:Name=l5inject_base
3-IsRelative=1
4:Path=tasnlvrf.l5inject_base
5-
6-[Profile0]
/home/user/.tb/tor-browser/Browser/TorBrowser/Data/Browser/tasnlvrf.l5inject_base
[rc=0]
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e5bb7af4732d7931e29bf5426f3be481bb4b2ce3/proofs/Kicksecure__open-link-confirmation__6/logs/before-base.log

</details>

<details><summary>After: head 8342bc55 DEB, -CreateProfile refused</summary>

```text
=== Kicksecure/open-link-confirmation#6 (head) 2026-12-13T01:41:43Z ===
dom0 boot_id: 4d6f005e-c18b-4773-b40e-82a531d9513a
PR head SHA: 8342bc5541e3d5b89f6940d4abe7a580aac7bc37 (base: 064fb33cfbbfd9559f4fcdc9e07a482280eff0c3)
6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
[test-ws:root]$ dpkg -l open-link-confirmation helper-scripts msgcollector; sha256sum /usr/libexec/open-link-confirmation/open-link-confirmation; readlink -f /usr/bin/x-www-browser
Desired=Unknown/Install/Remove/Purge/Hold
| Status=Not/Inst/Conf-files/Unpacked/halF-conf/Half-inst/trig-aWait/Trig-pend
|/ Err?=(none)/Reinst-required (Status,Err: uppercase=bad)
||/ Name                   Version      Architecture Description
+++-======================-============-============-=================================================
ii  helper-scripts         3:55.8-1     all          Helper scripts useful for Linux Distributions
ii  msgcollector           3:18.2-1     all          Command Line Interface Messages Toolkit Library
ii  open-link-confirmation 3:9.5-1      all          confirmation dialog before opening links or files
dc882341686cc2020c35132b3a13071b6dbe85fb4ba0ad8023a33b02769ab01a  /usr/libexec/open-link-confirmation/open-link-confirmation
/usr/libexec/open-link-confirmation/open-link-confirmation
[rc=0]
[test-ws:user]$ rm -rf ~/.tb/tor-browser/Browser/TorBrowser/Data/Browser/*l5inject* 2>/dev/null || true; sed -i "/l5inject/,+4d" ~/.tb/tor-browser/Browser/TorBrowser/Data/Browser/profiles.ini 2>/dev/null || true
[rc=0]
--- Step A (GUI on dom0 :0): invoking /usr/bin/x-www-browser -CreateProfile l5inject_head ---
-rw-r--r-- 1 root root 60K Dec 13 01:41 /root/e2e/screens/olc6-head-1-option-dialog.png
[test-ws:user]$ pkill -f generic_gui_message.py || true
[rc=0]
[test-ws:user]$ echo gui-rc=$(cat /tmp/olc-gui-head.rc 2>/dev/null); cat /tmp/olc-gui-head.out 2>/dev/null
gui-rc=1
[rc=0]
--- Step B (confirmation skipped as on first DispVM run / link_confirmation_for_links=0): /usr/bin/x-www-browser -CreateProfile l5inject_head ---
[test-ws:user]$ DISPLAY=:0 link_confirmation_for_links=0 timeout 90 /usr/bin/x-www-browser -CreateProfile l5inject_head; echo skip-confirm-rc=$?
skip-confirm-rc=1
[rc=0]
--- Checking Tor Browser profiles.ini for injected profile l5inject_head:
[test-ws:user]$ grep -n -C 2 'l5inject_head' ~/.tb/tor-browser/Browser/TorBrowser/Data/Browser/profiles.ini 2>&1 || echo 'NO_INJECTED_PROFILE'; ls -d ~/.tb/tor-browser/Browser/TorBrowser/Data/Browser/*l5inject_head* 2>&1 || true
NO_INJECTED_PROFILE
ls: cannot access '/home/user/.tb/tor-browser/Browser/TorBrowser/Data/Browser/*l5inject_head*': No such file or directory
[rc=0]
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e5bb7af4732d7931e29bf5426f3be481bb4b2ce3/proofs/Kicksecure__open-link-confirmation__6/logs/after-head.log

</details>

<details><summary>Regression on head: TemplateVM path and a normal URL in Tor Browser</summary>

```text
=== Kicksecure/open-link-confirmation#6 (head) 2026-12-13T01:41:43Z ===
dom0 boot_id: 4d6f005e-c18b-4773-b40e-82a531d9513a
PR head SHA: 8342bc5541e3d5b89f6940d4abe7a580aac7bc37 (base: 064fb33cfbbfd9559f4fcdc9e07a482280eff0c3)
6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
[test-ws:root]$ dpkg -l open-link-confirmation helper-scripts msgcollector; sha256sum /usr/libexec/open-link-confirmation/open-link-confirmation; readlink -f /usr/bin/x-www-browser
Desired=Unknown/Install/Remove/Purge/Hold
| Status=Not/Inst/Conf-files/Unpacked/halF-conf/Half-inst/trig-aWait/Trig-pend
|/ Err?=(none)/Reinst-required (Status,Err: uppercase=bad)
||/ Name                   Version      Architecture Description
+++-======================-============-============-=================================================
ii  helper-scripts         3:55.8-1     all          Helper scripts useful for Linux Distributions
ii  msgcollector           3:18.2-1     all          Command Line Interface Messages Toolkit Library
ii  open-link-confirmation 3:9.5-1      all          confirmation dialog before opening links or files
dc882341686cc2020c35132b3a13071b6dbe85fb4ba0ad8023a33b02769ab01a  /usr/libexec/open-link-confirmation/open-link-confirmation

--- Step C (TemplateVM qubes_redirect -- check): verify -- is passed before argument to link_confirmation_vm_open_tool ---
[test-ws:user]$ mkdir -p /tmp/l5mock && printf "#!/bin/sh\nprintf \"mock-tool args: [%%s] [%%s]\\n\" \"\$1\" \"\$2\"\n" > /tmp/l5mock/mock-qvm-open && chmod +x /tmp/l5mock/mock-qvm-open
[rc=0]
[test-ws:root]$ touch /run/qubes/this-is-templatevm; su - user -c "link_confirmation_vm_open_tool=/tmp/l5mock/mock-qvm-open /usr/bin/x-www-browser https://check.torproject.org/"; rc1=$?; su - user -c "DISPLAY=:0 link_confirmation_vm_open_tool=/tmp/l5mock/mock-qvm-open /usr/bin/x-www-browser --option-like >/tmp/t 2>&1" & sleep 3; pkill -f generic_gui_message.py || true; wait; su - user -c "cat /tmp/t"; rm -f /run/qubes/this-is-templatevm; echo "template-redirect-normal-rc=$rc1"
QStandardPaths: XDG_RUNTIME_DIR not set, defaulting to '/tmp/user/1000/runtime-user'
template-redirect-normal-rc=0
[rc=0]
--- Step D (Normal-use GUI regression on dom0 :0): opening https://check.torproject.org/ via /usr/bin/x-www-browser into Tor Browser ---
-rw-r--r-- 1 root root 65K Dec 13 01:42 /root/e2e/screens/olc6-head-2-normal-confirm-dialog.png
[test-ws:user]$ pkill -f generic_gui_message.py || true
[rc=0]
-rw-r--r-- 1 root root 42K Dec 13 01:45 /root/e2e/screens/olc6-head-3-torbrowser-opened.png
[test-ws:user]$ ps -eo pid,comm,args | grep -E "firefox|torbrowser" | grep -v grep || true; pkill -f "firefox.real" 2>/dev/null || pkill -f "torbrowser" 2>/dev/null || true
   4148 torbrowser      /bin/bash /usr/bin/torbrowser https://check.torproject.org/
   4221 firefox.real    ./firefox.real --allow-remote https://check.torproject.org/
   4382 Socket Process  /home/user/.tb/tor-browser/Browser/firefox.real -contentproc -parentBuildID 20260628123000 -prefsHandle 0:26250 -prefMapHandle 1:269116 -sandboxReporter 2 -chrootClient 3 -ipcHandle 4 -initialChannelId {2da2e531-e194-4db9-a338-5c287cbaddec} -parentPid 4221 -appDir /home/user/.tb/tor-browser/Browser/browser 1 socket
   4463 WebExtensions   /home/user/.tb/tor-browser/Browser/firefox.real -contentproc -isForBrowser -prefsHandle 0:27840 -prefMapHandle 1:269116 -jsInitHandle 2:242716 -parentBuildID 20260628123000 -sandboxReporter 3 -chrootClient 4 -ipcHandle 5 -initialChannelId {b5248928-3f54-4530-8e5d-160026fc29d0} -parentPid 4221 -greomni /home/user/.tb/tor-browser/Browser/omni.ja -appomni /home/user/.tb/tor-browser/Browser/browser/omni.ja -appDir /home/user/.tb/tor-browser/Browser/browser 2 tab
   4473 RDD Process     /home/user/.tb/tor-browser/Browser/firefox.real -contentproc -parentBuildID 20260628123000 -prefsHandle 0:27885 -prefMapHandle 1:269116 -sandboxReporter 2 -chrootClient 3 -ipcHandle 4 -initialChannelId {ef265135-d487-4021-892a-cb0dfd820355} -parentPid 4221 -appDir /home/user/.tb/tor-browser/Browser/browser 3 rdd
   4511 Isolated Web Co /home/user/.tb/tor-browser/Browser/firefox.real -contentproc -isForBrowser -prefsHandle 0:27406 -prefMapHandle 1:269116 -jsInitHandle 2:242716 -parentBuildID 20260628123000 -sandboxReporter 3 -chrootClient 4 -ipcHandle 5 -initialChannelId {2a07ad92-9e44-43b9-91fc-f34e27f60382} -parentPid 4221 -greomni /home/user/.tb/tor-browser/Browser/omni.ja -appomni /home/user/.tb/tor-browser/Browser/browser/omni.ja -appDir /home/user/.tb/tor-browser/Browser/browser 4 tab
[rc=0]
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e5bb7af4732d7931e29bf5426f3be481bb4b2ce3/proofs/Kicksecure__open-link-confirmation__6/logs/regression-template-and-torbrowser.log

</details>

Written with AI assistance.
