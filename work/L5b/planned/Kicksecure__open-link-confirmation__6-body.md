`open-link-confirmation` passes user-supplied link or file arguments to the configured browser after `--`, yet Debian's `chromium` wrapper strips `--` and Firefox-based browsers (including Tor Browser) continue parsing command-line flags such as `-CreateProfile` after `--`. In a TemplateVM, `qubes_redirect()` also invoked `qvm-open-in-dvm` without `--`.

This rejects any argument starting with `-` upfront with a `Link Confirm Open ERROR` dialog (`exit 1`) before confirmation or browser invocation, and adds `--` when forwarding to `link_confirmation_vm_open_tool` (`qvm-open-in-dvm`).

### Verification

Tested end to end on Qubes OS 4.3.2 (Whonix-Workstation 18 / Debian 13.5, `helper-scripts` `3:55.8-1`, `msgcollector` `3:18.2-1`, real Tor Browser), installing `open-link-confirmation` `3:9.5-1` `.deb` packages built from base `064fb33c` and PR head `8342bc55` (nested KVM lab, KSM enabled at L0; functional and GUI check):

```text
# Base 064fb33c DEB (link_confirmation_for_links=0 /usr/bin/x-www-browser -CreateProfile l5inject_base):
skip-confirm-rc=0
1-[Profile1]
2:Name=l5inject_base
4:Path=tasnlvrf.l5inject_base

# PR #6 head 8342bc55 DEB:
gui-rc=1
skip-confirm-rc=1
NO_INJECTED_PROFILE
```

TemplateVM redirection passed `--` before normal URLs (`rc=0`) while rejecting `--option-like`, and opening `https://check.torproject.org/` showed the normal `Confirm Open` prompt and launched Tor Browser on dom0 `:0`. (On the base run, Step A ran before `msgcollector` `3:18.2-1` was installed in the clone, while Step B exercised the full Tor Browser invocation and `profiles.ini` write; both `helper-scripts` `3:55.8-1` and `msgcollector` `3:18.2-1` were installed for the PR #6 head GUI and regression screenshots.)

![Link Confirm Open ERROR dialog blocking -CreateProfile l5inject_head](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/e5bb7af4732d7931e29bf5426f3be481bb4b2ce3/proofs/Kicksecure__open-link-confirmation__6/screens/olc6-head-1-option-dialog.png)

![Confirm Open dialog for https://check.torproject.org/](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/e5bb7af4732d7931e29bf5426f3be481bb4b2ce3/proofs/Kicksecure__open-link-confirmation__6/screens/olc6-head-2-normal-confirm-dialog.png)

![Tor Browser opening https://check.torproject.org/ on dom0 :0](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/e5bb7af4732d7931e29bf5426f3be481bb4b2ce3/proofs/Kicksecure__open-link-confirmation__6/screens/olc6-head-3-torbrowser-opened.png)

Full end-to-end record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e5bb7af4732d7931e29bf5426f3be481bb4b2ce3/proofs/Kicksecure__open-link-confirmation__6/README.md

Full traces of the runs above (verbatim; lab host names scrubbed):

<details><summary>Before: base 064fb33c DEB creating injected Tor Browser profile via -CreateProfile</summary>

```text
=== Kicksecure/open-link-confirmation#6 (base) 2026-12-13T01:33:42Z ===
dom0 boot_id: 4d6f005e-c18b-4773-b40e-82a531d9513a
PR head SHA: 8342bc5541e3d5b89f6940d4abe7a580aac7bc37 (base: 064fb33cfbbfd9559f4fcdc9e07a482280eff0c3)
6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
[e2e-l5-olc:root]$ dpkg -l open-link-confirmation helper-scripts msgcollector; sha256sum /usr/libexec/open-link-confirmation/open-link-confirmation; readlink -f /usr/bin/x-www-browser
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
[e2e-l5-olc:user]$ rm -rf ~/.tb/tor-browser/Browser/TorBrowser/Data/Browser/*l5inject* 2>/dev/null || true; sed -i "/l5inject/,+4d" ~/.tb/tor-browser/Browser/TorBrowser/Data/Browser/profiles.ini 2>/dev/null || true
[rc=0]
--- Step A (GUI on dom0 :0): invoking /usr/bin/x-www-browser -CreateProfile l5inject_base ---
-rw-r--r-- 1 root root 39K Dec 13 01:33 /root/completion-20261212/L5-e2e-whonix/screens/olc6-base-1-option-dialog.png
[e2e-l5-olc:user]$ pkill -f generic_gui_message.py || true
[rc=0]
[e2e-l5-olc:user]$ echo gui-rc=$(cat /tmp/olc-gui-base.rc 2>/dev/null); cat /tmp/olc-gui-base.out 2>/dev/null
gui-rc=127
/usr/bin/x-www-browser: line 443: /usr/libexec/msgcollector/generic_gui_message.py: No such file or directory
/usr/bin/x-www-browser: line 70: /usr/libexec/msgcollector/br_add.py: No such file or directory
/usr/bin/x-www-browser: line 70: /usr/libexec/msgcollector/br_add.py: No such file or directory
[rc=0]
--- Step B (confirmation skipped as on first DispVM run / link_confirmation_for_links=0): /usr/bin/x-www-browser -CreateProfile l5inject_base ---
[e2e-l5-olc:user]$ DISPLAY=:0 link_confirmation_for_links=0 timeout 90 /usr/bin/x-www-browser -CreateProfile l5inject_base; echo skip-confirm-rc=$?
skip-confirm-rc=0
[rc=0]
--- Checking Tor Browser profiles.ini for injected profile l5inject_base:
[e2e-l5-olc:user]$ grep -n -C 2 'l5inject_base' ~/.tb/tor-browser/Browser/TorBrowser/Data/Browser/profiles.ini 2>&1 || echo 'NO_INJECTED_PROFILE'; ls -d ~/.tb/tor-browser/Browser/TorBrowser/Data/Browser/*l5inject_base* 2>&1 || true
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

<details><summary>After: PR #6 head 8342bc55 DEB rejecting -CreateProfile with Link Confirm Open ERROR</summary>

```text
=== Kicksecure/open-link-confirmation#6 (head) 2026-12-13T01:41:43Z ===
dom0 boot_id: 4d6f005e-c18b-4773-b40e-82a531d9513a
PR head SHA: 8342bc5541e3d5b89f6940d4abe7a580aac7bc37 (base: 064fb33cfbbfd9559f4fcdc9e07a482280eff0c3)
6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
[e2e-l5-olc:root]$ dpkg -l open-link-confirmation helper-scripts msgcollector; sha256sum /usr/libexec/open-link-confirmation/open-link-confirmation; readlink -f /usr/bin/x-www-browser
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
[e2e-l5-olc:user]$ rm -rf ~/.tb/tor-browser/Browser/TorBrowser/Data/Browser/*l5inject* 2>/dev/null || true; sed -i "/l5inject/,+4d" ~/.tb/tor-browser/Browser/TorBrowser/Data/Browser/profiles.ini 2>/dev/null || true
[rc=0]
--- Step A (GUI on dom0 :0): invoking /usr/bin/x-www-browser -CreateProfile l5inject_head ---
-rw-r--r-- 1 root root 60K Dec 13 01:41 /root/completion-20261212/L5-e2e-whonix/screens/olc6-head-1-option-dialog.png
[e2e-l5-olc:user]$ pkill -f generic_gui_message.py || true
[rc=0]
[e2e-l5-olc:user]$ echo gui-rc=$(cat /tmp/olc-gui-head.rc 2>/dev/null); cat /tmp/olc-gui-head.out 2>/dev/null
gui-rc=1
[rc=0]
--- Step B (confirmation skipped as on first DispVM run / link_confirmation_for_links=0): /usr/bin/x-www-browser -CreateProfile l5inject_head ---
[e2e-l5-olc:user]$ DISPLAY=:0 link_confirmation_for_links=0 timeout 90 /usr/bin/x-www-browser -CreateProfile l5inject_head; echo skip-confirm-rc=$?
skip-confirm-rc=1
[rc=0]
--- Checking Tor Browser profiles.ini for injected profile l5inject_head:
[e2e-l5-olc:user]$ grep -n -C 2 'l5inject_head' ~/.tb/tor-browser/Browser/TorBrowser/Data/Browser/profiles.ini 2>&1 || echo 'NO_INJECTED_PROFILE'; ls -d ~/.tb/tor-browser/Browser/TorBrowser/Data/Browser/*l5inject_head* 2>&1 || true
NO_INJECTED_PROFILE
ls: cannot access '/home/user/.tb/tor-browser/Browser/TorBrowser/Data/Browser/*l5inject_head*': No such file or directory
[rc=0]
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e5bb7af4732d7931e29bf5426f3be481bb4b2ce3/proofs/Kicksecure__open-link-confirmation__6/logs/after-head.log

</details>

<details><summary>Normal-use regression: TemplateVM -- forwarding and opening https://check.torproject.org/ in Tor Browser</summary>

```text
=== Kicksecure/open-link-confirmation#6 (head) 2026-12-13T01:41:43Z ===
dom0 boot_id: 4d6f005e-c18b-4773-b40e-82a531d9513a
PR head SHA: 8342bc5541e3d5b89f6940d4abe7a580aac7bc37 (base: 064fb33cfbbfd9559f4fcdc9e07a482280eff0c3)
6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
[e2e-l5-olc:root]$ dpkg -l open-link-confirmation helper-scripts msgcollector; sha256sum /usr/libexec/open-link-confirmation/open-link-confirmation; readlink -f /usr/bin/x-www-browser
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
[e2e-l5-olc:user]$ mkdir -p /tmp/l5mock && printf "#!/bin/sh\nprintf \"mock-tool args: [%%s] [%%s]\\n\" \"\$1\" \"\$2\"\n" > /tmp/l5mock/mock-qvm-open && chmod +x /tmp/l5mock/mock-qvm-open
[rc=0]
[e2e-l5-olc:root]$ touch /run/qubes/this-is-templatevm; su - user -c "link_confirmation_vm_open_tool=/tmp/l5mock/mock-qvm-open /usr/bin/x-www-browser https://check.torproject.org/"; rc1=$?; su - user -c "DISPLAY=:0 link_confirmation_vm_open_tool=/tmp/l5mock/mock-qvm-open /usr/bin/x-www-browser --option-like >/tmp/t 2>&1" & sleep 3; pkill -f generic_gui_message.py || true; wait; su - user -c "cat /tmp/t"; rm -f /run/qubes/this-is-templatevm; echo "template-redirect-normal-rc=$rc1"
QStandardPaths: XDG_RUNTIME_DIR not set, defaulting to '/tmp/user/1000/runtime-user'
template-redirect-normal-rc=0
[rc=0]
--- Step D (Normal-use GUI regression on dom0 :0): opening https://check.torproject.org/ via /usr/bin/x-www-browser into Tor Browser ---
-rw-r--r-- 1 root root 65K Dec 13 01:42 /root/completion-20261212/L5-e2e-whonix/screens/olc6-head-2-normal-confirm-dialog.png
[e2e-l5-olc:user]$ pkill -f generic_gui_message.py || true
[rc=0]
-rw-r--r-- 1 root root 42K Dec 13 01:45 /root/completion-20261212/L5-e2e-whonix/screens/olc6-head-3-torbrowser-opened.png
[e2e-l5-olc:user]$ ps -eo pid,comm,args | grep -E "firefox|torbrowser" | grep -v grep || true; pkill -f "firefox.real" 2>/dev/null || pkill -f "torbrowser" 2>/dev/null || true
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

<details><summary>Static checks: bash -n and shellcheck -S error</summary>

```text
$ head_sha=8342bc5541e3d5b89f6940d4abe7a580aac7bc37
$ bash -n trees/head/open-link-confirmation/usr/libexec/open-link-confirmation/open-link-confirmation && echo bash-n-ok
bash-n-ok
$ shellcheck -S error trees/head/open-link-confirmation/usr/libexec/open-link-confirmation/open-link-confirmation && echo shellcheck-ok
shellcheck-ok
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e5bb7af4732d7931e29bf5426f3be481bb4b2ce3/proofs/Kicksecure__open-link-confirmation__6/logs/unit-ci.log

</details>

Fixes #5

Written with AI assistance.
