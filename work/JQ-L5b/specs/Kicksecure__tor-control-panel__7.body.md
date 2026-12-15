`tcp-write-torrc`, which runs as root through `leaprun`, checks the new Tor configuration with `unicode-show` and `tcp-validate-torrc` but doesn't exit when a check fails, so an invalid or unexpected configuration still replaces `/usr/local/etc/torrc.d/40_tor_control_panel.conf` and the call returns 0. `unicode-show` also gets a `--` it doesn't accept, so it fails on every call, even for plain ASCII. And `tcpl_parse_torrc()` accepts any `ClientTransportPlugin` line, including one without a command or with an arbitrary `exec` path.

This drops the `--`, exits 1 when either check fails (before the file is moved into place), and makes `tcpl_parse_torrc()` accept only the exact `ClientTransportPlugin` lines that `tcpl_write_torrc()` writes. It's low priority: `user` is in group `debian-tor` and can already send `SETCONF` to Tor (see #6).

Fixes #6

Key lines from the live runs (full traces below):

```text
# base 1c65cc0f: every case returns 0, and unicode-show complains even about clean input
CASE=valid_clean leaprun_rc=0
  stderr: '/usr/libexec/tor-control-panel/tcp-write-torrc: ERROR: Tor configuration contains potentially malicious Unicode!'
CASE=bad_plugin_path leaprun_rc=0
# 40_tor_control_panel.conf afterwards (cat -A); it also passes tcp-validate-torrc and tor --verify-config
ClientTransportPlugin snowflake exec /home/user/l5-evil-plugin --flag$
# head 7d03d493: in every refused case the file keeps its previous content ("# sentinel-before")
CASE=valid_clean leaprun_rc=0
  stderr: ''
CASE=invalid_opt leaprun_rc=1
  stderr: "/usr/libexec/tor-control-panel/tcp-write-torrc: ERROR: Could not parse torrc: 'Unrecognized config command 'L5NotATorOption'!'"
CASE=bad_plugin_path leaprun_rc=1
  stderr: "/usr/libexec/tor-control-panel/tcp-write-torrc: ERROR: Could not parse torrc: 'Unexpected ClientTransportPlugin line for 'snowflake'!'"
CASE=short_plugin leaprun_rc=1
  stderr: "/usr/libexec/tor-control-panel/tcp-write-torrc: ERROR: Could not parse torrc: 'Insufficient arguments for ClientTransportPlugin!'"
CASE=bidi_unicode leaprun_rc=1
  stderr: '/usr/libexec/tor-control-panel/tcp-write-torrc: ERROR: Tor configuration contains potentially malicious Unicode!'
```

On base, `invalid_opt` (`L5NotATorOption 1`), `short_plugin` (`ClientTransportPlugin obfs4`) and `bidi_unicode` (a U+202E character in a comment) were written as well; the first two leave a configuration that `tor --verify-config` rejects.

Normal use on the head build: Tor running through obfs4 bridges with a configuration in `40_tor_control_panel.conf` (full-screen capture of dom0's display):

![Tor Control Panel showing Tor running with obfs4 bridges on the PR head build](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/5114cceb12bfd690c00efb311ea8ca695a8df825/proofs/Kicksecure__tor-control-panel__7/screens/tcp7-head-2-panel-bridges.png)

Tested on Qubes OS 4.3.2 in a nested KVM lab (KSM on at the outer host; functional and GUI checks only). `tor-control-panel` `1:8.9-1` `.deb` packages built from base `1c65cc0f` and this PR's head `7d03d493` were installed in a `whonix-gateway-18` clone (Debian 13.5, `tor` `0.4.9.11`, `obfs4proxy` `0.0.14`, `helper-scripts` `3:55.8-1`, `privleap` `3:7.2-1`), and each case sent a configuration to `leaprun tcp-write-torrc` as `user`. On the head build, an obfs4 bridge configuration in `40_tor_control_panel.conf` passed `tcp-validate-torrc` and `tor --verify-config`, Tor bootstrapped to 100% through the bridges, and the panel showed `Bridges type: obfs4`. In that run the test client's `leaprun tcp-write-torrc` call timed out after 20 seconds, although the file ended up with the configuration it sent; the cases above, run later with a reworked client, returned normally on both builds. A direct `tcpl_parse_torrc()` check accepts the obfs4 and snowflake plugin lines on both builds and rejects the short and injected ones only on head (log below).

Not tested: live `snowflake`, `meek_lite` and `webtunnel` bridge connections. The sandbox runs with 10 legitimate configurations (obfs4, snowflake, meek_lite, proxies) and hostile inputs are in #6.

Full end-to-end record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5114cceb12bfd690c00efb311ea8ca695a8df825/proofs/Kicksecure__tor-control-panel__7/README.md

Full traces of the runs above (verbatim; lab host names removed):

<details><summary>Before: base 1c65cc0f DEB, five leaprun tcp-write-torrc cases</summary>

```text
=== Kicksecure/tor-control-panel#7 (base) FIFO cases 2026-12-13T01:34:04Z ===
dom0 boot_id: 4d6f005e-c18b-4773-b40e-82a531d9513a
PR head SHA: 7d03d4939c58025b560c9d8c13d405c05b858ff0 (base: 1c65cc0f0bb1eb783bd1fafe2180692eead2b3d8)
[test-gw2:root]$ dpkg -l tor-control-panel helper-scripts tor obfs4proxy snowflake-client; sha256sum /usr/libexec/tor-control-panel/tcp-write-torrc /usr/lib/python3/dist-packages/tor_control_panel/tor_control_panel_lib.py
Desired=Unknown/Install/Remove/Purge/Hold
| Status=Not/Inst/Conf-files/Unpacked/halF-conf/Half-inst/trig-aWait/Trig-pend
|/ Err?=(none)/Reinst-required (Status,Err: uppercase=bad)
||/ Name              Version                 Architecture Description
+++-=================-=======================-============-=====================================================
ii  helper-scripts    3:55.8-1                all          Helper scripts useful for Linux Distributions
ii  obfs4proxy        0.0.14-2+b5             amd64        pluggable transport proxy for Tor, implementing obfs4
ii  snowflake-client  2.5.1-1+b16             amd64        WebRTC pluggable transport for Tor (client)
ii  tor               0.4.9.11-1~d13.trixie+1 amd64        anonymizing overlay network for TCP
ii  tor-control-panel 1:8.9-1                 all          Tor Control Graphical User Interfaces
632557d20807b20d54ce161dd81031625c81daeca4d4f378a0498b391f59a80f  /usr/libexec/tor-control-panel/tcp-write-torrc
1731b5f7eb746b0fa6779958a775b258c0ee3c3bf9c766a933512ed91bb5d250  /usr/lib/python3/dist-packages/tor_control_panel/tor_control_panel_lib.py
[rc=0]
--- Testing tcp-write-torrc case: valid_clean ---
[test-gw2:root]$ printf "# sentinel-before\n" > /usr/local/etc/torrc.d/40_tor_control_panel.conf; chown root:root /usr/local/etc/torrc.d/40_tor_control_panel.conf; chmod 644 /usr/local/etc/torrc.d/40_tor_control_panel.conf
[rc=0]
[test-gw2:root]$ su - user -c 'python3 /tmp/tcp_fifo_clean.py valid_clean'
CASE=valid_clean leaprun_rc=0
  stdout: "mode of '/usr/local/etc/torrc.d/40_tor_control_panel.conf' retained as 0644 (rw-r--r--)"
  stderr: '/usr/libexec/tor-control-panel/tcp-write-torrc: ERROR: Tor configuration contains potentially malicious Unicode!'
[rc=0]
[test-gw2:root]$ echo "40_tor_control_panel.conf after:"; cat -A /usr/local/etc/torrc.d/40_tor_control_panel.conf; /usr/libexec/tor-control-panel/tcp-validate-torrc /usr/local/etc/torrc.d/40_tor_control_panel.conf 2>&1; echo "validate-rc=$?"; sudo -u debian-tor tor --verify-config >/dev/null 2>&1; echo "tor-verify-rc=$?"
40_tor_control_panel.conf after:
# Managed by tor-control-panel$
DisableNetwork 0$
validate-rc=0
tor-verify-rc=0
[rc=0]
--- Testing tcp-write-torrc case: invalid_opt ---
[test-gw2:root]$ printf "# sentinel-before\n" > /usr/local/etc/torrc.d/40_tor_control_panel.conf; chown root:root /usr/local/etc/torrc.d/40_tor_control_panel.conf; chmod 644 /usr/local/etc/torrc.d/40_tor_control_panel.conf
[rc=0]
[test-gw2:root]$ su - user -c 'python3 /tmp/tcp_fifo_clean.py invalid_opt'
CASE=invalid_opt leaprun_rc=0
  stdout: "/usr/libexec/tor-control-panel/tcp-write-torrc: ERROR: Could not parse torrc: 'Unrecognized config command 'L5NotATorOption'!'\nmode of '/usr/local/etc/torrc.d/40_tor_control_panel.conf' retained as 0644 (rw-r--r--)"
  stderr: '/usr/libexec/tor-control-panel/tcp-write-torrc: ERROR: Tor configuration contains potentially malicious Unicode!'
[rc=0]
[test-gw2:root]$ echo "40_tor_control_panel.conf after:"; cat -A /usr/local/etc/torrc.d/40_tor_control_panel.conf; /usr/libexec/tor-control-panel/tcp-validate-torrc /usr/local/etc/torrc.d/40_tor_control_panel.conf 2>&1; echo "validate-rc=$?"; sudo -u debian-tor tor --verify-config >/dev/null 2>&1; echo "tor-verify-rc=$?"
40_tor_control_panel.conf after:
UseBridges 1$
L5NotATorOption 1$
Could not parse torrc: 'Unrecognized config command 'L5NotATorOption'!'
validate-rc=1
tor-verify-rc=1
[rc=0]
--- Testing tcp-write-torrc case: bad_plugin_path ---
[test-gw2:root]$ printf "# sentinel-before\n" > /usr/local/etc/torrc.d/40_tor_control_panel.conf; chown root:root /usr/local/etc/torrc.d/40_tor_control_panel.conf; chmod 644 /usr/local/etc/torrc.d/40_tor_control_panel.conf
[rc=0]
[test-gw2:root]$ su - user -c 'python3 /tmp/tcp_fifo_clean.py bad_plugin_path'
CASE=bad_plugin_path leaprun_rc=0
  stdout: "mode of '/usr/local/etc/torrc.d/40_tor_control_panel.conf' retained as 0644 (rw-r--r--)"
  stderr: '/usr/libexec/tor-control-panel/tcp-write-torrc: ERROR: Tor configuration contains potentially malicious Unicode!'
[rc=0]
[test-gw2:root]$ echo "40_tor_control_panel.conf after:"; cat -A /usr/local/etc/torrc.d/40_tor_control_panel.conf; /usr/libexec/tor-control-panel/tcp-validate-torrc /usr/local/etc/torrc.d/40_tor_control_panel.conf 2>&1; echo "validate-rc=$?"; sudo -u debian-tor tor --verify-config >/dev/null 2>&1; echo "tor-verify-rc=$?"
40_tor_control_panel.conf after:
ClientTransportPlugin obfs4 exec /usr/bin/obfs4proxy$
ClientTransportPlugin snowflake exec /home/user/l5-evil-plugin --flag$
UseBridges 1$
Bridge obfs4 192.0.2.1:443 0123456789ABCDEF0123456789ABCDEF01234567 cert=AAAA iat-mode=0$
validate-rc=0
tor-verify-rc=0
[rc=0]
--- Testing tcp-write-torrc case: short_plugin ---
[test-gw2:root]$ printf "# sentinel-before\n" > /usr/local/etc/torrc.d/40_tor_control_panel.conf; chown root:root /usr/local/etc/torrc.d/40_tor_control_panel.conf; chmod 644 /usr/local/etc/torrc.d/40_tor_control_panel.conf
[rc=0]
[test-gw2:root]$ su - user -c 'python3 /tmp/tcp_fifo_clean.py short_plugin'
CASE=short_plugin leaprun_rc=0
  stdout: "mode of '/usr/local/etc/torrc.d/40_tor_control_panel.conf' retained as 0644 (rw-r--r--)"
  stderr: '/usr/libexec/tor-control-panel/tcp-write-torrc: ERROR: Tor configuration contains potentially malicious Unicode!'
[rc=0]
[test-gw2:root]$ echo "40_tor_control_panel.conf after:"; cat -A /usr/local/etc/torrc.d/40_tor_control_panel.conf; /usr/libexec/tor-control-panel/tcp-validate-torrc /usr/local/etc/torrc.d/40_tor_control_panel.conf 2>&1; echo "validate-rc=$?"; sudo -u debian-tor tor --verify-config >/dev/null 2>&1; echo "tor-verify-rc=$?"
40_tor_control_panel.conf after:
ClientTransportPlugin obfs4$
validate-rc=0
tor-verify-rc=1
[rc=0]
--- Testing tcp-write-torrc case: bidi_unicode ---
[test-gw2:root]$ printf "# sentinel-before\n" > /usr/local/etc/torrc.d/40_tor_control_panel.conf; chown root:root /usr/local/etc/torrc.d/40_tor_control_panel.conf; chmod 644 /usr/local/etc/torrc.d/40_tor_control_panel.conf
[rc=0]
[test-gw2:root]$ su - user -c 'python3 /tmp/tcp_fifo_clean.py bidi_unicode'
CASE=bidi_unicode leaprun_rc=0
  stdout: "mode of '/usr/local/etc/torrc.d/40_tor_control_panel.conf' retained as 0644 (rw-r--r--)"
  stderr: '/usr/libexec/tor-control-panel/tcp-write-torrc: ERROR: Tor configuration contains potentially malicious Unicode!'
[rc=0]
[test-gw2:root]$ echo "40_tor_control_panel.conf after:"; cat -A /usr/local/etc/torrc.d/40_tor_control_panel.conf; /usr/libexec/tor-control-panel/tcp-validate-torrc /usr/local/etc/torrc.d/40_tor_control_panel.conf 2>&1; echo "validate-rc=$?"; sudo -u debian-tor tor --verify-config >/dev/null 2>&1; echo "tor-verify-rc=$?"
40_tor_control_panel.conf after:
# bridge comment M-bM-^@M-. hidden$
DisableNetwork 0$
validate-rc=0
tor-verify-rc=0
[rc=0]
[test-gw2:root]$ rm -f /usr/local/etc/torrc.d/40_tor_control_panel.conf; systemctl reload-or-restart tor@default
[rc=0]
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5114cceb12bfd690c00efb311ea8ca695a8df825/proofs/Kicksecure__tor-control-panel__7/logs/before-base.log

</details>

<details><summary>After: head 7d03d493 DEB, the same five cases</summary>

```text
=== Kicksecure/tor-control-panel#7 (head) FIFO cases 2026-12-13T01:46:00Z ===
dom0 boot_id: 4d6f005e-c18b-4773-b40e-82a531d9513a
PR head SHA: 7d03d4939c58025b560c9d8c13d405c05b858ff0 (base: 1c65cc0f0bb1eb783bd1fafe2180692eead2b3d8)
[test-gw2:root]$ dpkg -l tor-control-panel helper-scripts tor obfs4proxy snowflake-client; sha256sum /usr/libexec/tor-control-panel/tcp-write-torrc /usr/lib/python3/dist-packages/tor_control_panel/tor_control_panel_lib.py
Desired=Unknown/Install/Remove/Purge/Hold
| Status=Not/Inst/Conf-files/Unpacked/halF-conf/Half-inst/trig-aWait/Trig-pend
|/ Err?=(none)/Reinst-required (Status,Err: uppercase=bad)
||/ Name              Version                 Architecture Description
+++-=================-=======================-============-=====================================================
ii  helper-scripts    3:55.8-1                all          Helper scripts useful for Linux Distributions
ii  obfs4proxy        0.0.14-2+b5             amd64        pluggable transport proxy for Tor, implementing obfs4
ii  snowflake-client  2.5.1-1+b16             amd64        WebRTC pluggable transport for Tor (client)
ii  tor               0.4.9.11-1~d13.trixie+1 amd64        anonymizing overlay network for TCP
ii  tor-control-panel 1:8.9-1                 all          Tor Control Graphical User Interfaces
93dbccf32cc06c79d5e742c117940acf05129fee5405e70190ef7ad7bff1dcaf  /usr/libexec/tor-control-panel/tcp-write-torrc
4f0b4254f29335ed6bad292fd5876f672587b6360e16fd99016c5cf2ffb792d1  /usr/lib/python3/dist-packages/tor_control_panel/tor_control_panel_lib.py
[rc=0]
--- Testing tcp-write-torrc case: valid_clean ---
[test-gw2:root]$ printf "# sentinel-before\n" > /usr/local/etc/torrc.d/40_tor_control_panel.conf; chown root:root /usr/local/etc/torrc.d/40_tor_control_panel.conf; chmod 644 /usr/local/etc/torrc.d/40_tor_control_panel.conf
[rc=0]
[test-gw2:root]$ su - user -c 'python3 /tmp/tcp_fifo_clean.py valid_clean'
CASE=valid_clean leaprun_rc=0
  stdout: "mode of '/usr/local/etc/torrc.d/40_tor_control_panel.conf' retained as 0644 (rw-r--r--)"
  stderr: ''
[rc=0]
[test-gw2:root]$ echo "40_tor_control_panel.conf after:"; cat -A /usr/local/etc/torrc.d/40_tor_control_panel.conf; /usr/libexec/tor-control-panel/tcp-validate-torrc /usr/local/etc/torrc.d/40_tor_control_panel.conf 2>&1; echo "validate-rc=$?"; sudo -u debian-tor tor --verify-config >/dev/null 2>&1; echo "tor-verify-rc=$?"
40_tor_control_panel.conf after:
# Managed by tor-control-panel$
DisableNetwork 0$
validate-rc=0
tor-verify-rc=0
[rc=0]
--- Testing tcp-write-torrc case: invalid_opt ---
[test-gw2:root]$ printf "# sentinel-before\n" > /usr/local/etc/torrc.d/40_tor_control_panel.conf; chown root:root /usr/local/etc/torrc.d/40_tor_control_panel.conf; chmod 644 /usr/local/etc/torrc.d/40_tor_control_panel.conf
[rc=0]
[test-gw2:root]$ su - user -c 'python3 /tmp/tcp_fifo_clean.py invalid_opt'
CASE=invalid_opt leaprun_rc=1
  stdout: ''
  stderr: "/usr/libexec/tor-control-panel/tcp-write-torrc: ERROR: Could not parse torrc: 'Unrecognized config command 'L5NotATorOption'!'"
[rc=0]
[test-gw2:root]$ echo "40_tor_control_panel.conf after:"; cat -A /usr/local/etc/torrc.d/40_tor_control_panel.conf; /usr/libexec/tor-control-panel/tcp-validate-torrc /usr/local/etc/torrc.d/40_tor_control_panel.conf 2>&1; echo "validate-rc=$?"; sudo -u debian-tor tor --verify-config >/dev/null 2>&1; echo "tor-verify-rc=$?"
40_tor_control_panel.conf after:
# sentinel-before$
validate-rc=0
tor-verify-rc=0
[rc=0]
--- Testing tcp-write-torrc case: bad_plugin_path ---
[test-gw2:root]$ printf "# sentinel-before\n" > /usr/local/etc/torrc.d/40_tor_control_panel.conf; chown root:root /usr/local/etc/torrc.d/40_tor_control_panel.conf; chmod 644 /usr/local/etc/torrc.d/40_tor_control_panel.conf
[rc=0]
[test-gw2:root]$ su - user -c 'python3 /tmp/tcp_fifo_clean.py bad_plugin_path'
CASE=bad_plugin_path leaprun_rc=1
  stdout: ''
  stderr: "/usr/libexec/tor-control-panel/tcp-write-torrc: ERROR: Could not parse torrc: 'Unexpected ClientTransportPlugin line for 'snowflake'!'"
[rc=0]
[test-gw2:root]$ echo "40_tor_control_panel.conf after:"; cat -A /usr/local/etc/torrc.d/40_tor_control_panel.conf; /usr/libexec/tor-control-panel/tcp-validate-torrc /usr/local/etc/torrc.d/40_tor_control_panel.conf 2>&1; echo "validate-rc=$?"; sudo -u debian-tor tor --verify-config >/dev/null 2>&1; echo "tor-verify-rc=$?"
40_tor_control_panel.conf after:
# sentinel-before$
validate-rc=0
tor-verify-rc=0
[rc=0]
--- Testing tcp-write-torrc case: short_plugin ---
[test-gw2:root]$ printf "# sentinel-before\n" > /usr/local/etc/torrc.d/40_tor_control_panel.conf; chown root:root /usr/local/etc/torrc.d/40_tor_control_panel.conf; chmod 644 /usr/local/etc/torrc.d/40_tor_control_panel.conf
[rc=0]
[test-gw2:root]$ su - user -c 'python3 /tmp/tcp_fifo_clean.py short_plugin'
CASE=short_plugin leaprun_rc=1
  stdout: ''
  stderr: "/usr/libexec/tor-control-panel/tcp-write-torrc: ERROR: Could not parse torrc: 'Insufficient arguments for ClientTransportPlugin!'"
[rc=0]
[test-gw2:root]$ echo "40_tor_control_panel.conf after:"; cat -A /usr/local/etc/torrc.d/40_tor_control_panel.conf; /usr/libexec/tor-control-panel/tcp-validate-torrc /usr/local/etc/torrc.d/40_tor_control_panel.conf 2>&1; echo "validate-rc=$?"; sudo -u debian-tor tor --verify-config >/dev/null 2>&1; echo "tor-verify-rc=$?"
40_tor_control_panel.conf after:
# sentinel-before$
validate-rc=0
tor-verify-rc=0
[rc=0]
--- Testing tcp-write-torrc case: bidi_unicode ---
[test-gw2:root]$ printf "# sentinel-before\n" > /usr/local/etc/torrc.d/40_tor_control_panel.conf; chown root:root /usr/local/etc/torrc.d/40_tor_control_panel.conf; chmod 644 /usr/local/etc/torrc.d/40_tor_control_panel.conf
[rc=0]
[test-gw2:root]$ su - user -c 'python3 /tmp/tcp_fifo_clean.py bidi_unicode'
CASE=bidi_unicode leaprun_rc=1
  stdout: ''
  stderr: '/usr/libexec/tor-control-panel/tcp-write-torrc: ERROR: Tor configuration contains potentially malicious Unicode!'
[rc=0]
[test-gw2:root]$ echo "40_tor_control_panel.conf after:"; cat -A /usr/local/etc/torrc.d/40_tor_control_panel.conf; /usr/libexec/tor-control-panel/tcp-validate-torrc /usr/local/etc/torrc.d/40_tor_control_panel.conf 2>&1; echo "validate-rc=$?"; sudo -u debian-tor tor --verify-config >/dev/null 2>&1; echo "tor-verify-rc=$?"
40_tor_control_panel.conf after:
# sentinel-before$
validate-rc=0
tor-verify-rc=0
[rc=0]
[test-gw2:root]$ rm -f /usr/local/etc/torrc.d/40_tor_control_panel.conf; systemctl reload-or-restart tor@default
[rc=0]
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5114cceb12bfd690c00efb311ea8ca695a8df825/proofs/Kicksecure__tor-control-panel__7/logs/after-head.log

</details>

<details><summary>Regression on head: obfs4 bridge configuration, Tor bootstrap and the panel</summary>

```text
=== Kicksecure/tor-control-panel#7 (head) 2026-12-13T00:56:30Z ===
dom0 boot_id: 4d6f005e-c18b-4773-b40e-82a531d9513a
PR head SHA: 7d03d4939c58025b560c9d8c13d405c05b858ff0 (base: 1c65cc0f0bb1eb783bd1fafe2180692eead2b3d8)
6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
[test-gw:root]$ dpkg -l tor-control-panel tor obfs4proxy snowflake-client; sha256sum /usr/libexec/tor-control-panel/tcp-write-torrc /usr/lib/python3/dist-packages/tor_control_panel/tor_control_panel_lib.py
Desired=Unknown/Install/Remove/Purge/Hold
| Status=Not/Inst/Conf-files/Unpacked/halF-conf/Half-inst/trig-aWait/Trig-pend
|/ Err?=(none)/Reinst-required (Status,Err: uppercase=bad)
||/ Name              Version                 Architecture Description
+++-=================-=======================-============-=====================================================
ii  obfs4proxy        0.0.14-2+b5             amd64        pluggable transport proxy for Tor, implementing obfs4
ii  snowflake-client  2.5.1-1+b16             amd64        WebRTC pluggable transport for Tor (client)
ii  tor               0.4.9.11-1~d13.trixie+1 amd64        anonymizing overlay network for TCP
ii  tor-control-panel 1:8.9-1                 all          Tor Control Graphical User Interfaces

--- Launching real tor-control-panel GUI in test-gw on dom0 :0 ---
-rw-r--r-- 1 root root 78K Dec 13 00:59 /root/e2e/screens/tcp7-head-1-panel.png
[test-gw:user]$ pkill -f tor-control-panel || true
pkill: killing pid 5732 failed: Operation not permitted
pkill: killing pid 5735 failed: Operation not permitted
pkill: killing pid 5740 failed: Operation not permitted
pkill: killing pid 5764 failed: Operation not permitted
pkill: killing pid 6045 failed: Operation not permitted
[rc=0]
--- Normal-use regression: writing valid built-in obfs4/snowflake bridge config via tcp-write-torrc and connecting Tor ---
[test-gw:root]$ su - user -c 'python3 /tmp/tcp_fifo_test.py valid_bridge'
Traceback (most recent call last):
  File "/tmp/tcp_fifo_test.py", line 47, in <module>
    out, err = p.communicate(timeout=20)
               ~~~~~~~~~~~~~^^^^^^^^^^^^
  File "/usr/lib/python3.13/subprocess.py", line 1222, in communicate
    stdout, stderr = self._communicate(input, endtime, timeout)
                     ~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/subprocess.py", line 2129, in _communicate
    self._check_timeout(endtime, orig_timeout, stdout, stderr)
    ~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/subprocess.py", line 1269, in _check_timeout
    raise TimeoutExpired(
    ...<2 lines>...
            stderr=b''.join(stderr_seq) if stderr_seq else None)
subprocess.TimeoutExpired: Command '['leaprun', 'tcp-write-torrc']' timed out after 20 seconds
[rc=1]
[test-gw:root]$ cat /usr/local/etc/torrc.d/40_tor_control_panel.conf; /usr/libexec/tor-control-panel/tcp-validate-torrc /usr/local/etc/torrc.d/40_tor_control_panel.conf; echo "validate-rc=$?"; sudo -u debian-tor tor --verify-config | tail -5; echo "tor-verify-rc=$?"; systemctl restart tor@default
# Written via tcp-write-torrc regression check
DisableNetwork 0
UseBridges 1
ClientTransportPlugin obfs4 exec /usr/bin/obfs4proxy
Bridge obfs4 37.218.245.14:38224 D9A82D2F9C2F65A18407B1D2B764F130847F8B5D cert=bjRaMrr1BRiAW8IE9U5z27fQaYgOhX1UCmOpg2pFpoMvo6ZgQMzLsaTzzQNTlm7hNcb+Sg iat-mode=0
Bridge obfs4 209.148.46.65:443 74FAD13168806246602538555B5521A0383A1875 cert=ssH+9rP8dG2NLDN2XuFw63hIO/9MNNinLmxQDpVa+7kTOa9/m+tGWT1SmSYpQ9uTBGa6Hw iat-mode=0
Bridge obfs4 146.57.248.225:22 10A6CD36A537FCE513A322361547444B393989F0 cert=K1gDtDAIcUfeLqbstggjIw2rtgIKqdIhUlHp82XRqNSq/mtAjp1BIC9vHKJ2FAEpGssTPw iat-mode=0
Bridge obfs4 45.145.95.6:27015 C5B7CD6946FF10C5B3E89691A7D3F2C122D2117C cert=TD7PbUO0/0k6xYHMPW3vJxICfkMZNdkRrb63Zhl5j9dW3iRGiCx0A7mPhe5T2EDzQ35+Zw iat-mode=0
validate-rc=0
Dec 13 01:00:05.170 [notice] Including configuration file "/usr/local/etc/torrc.d/40_tor_control_panel.conf".
Dec 13 01:00:05.170 [notice] Including configuration file "/usr/local/etc/torrc.d/50_user.conf".
Dec 13 01:00:05.171 [notice] You configured a non-loopback address '10.137.0.25:5300' for DNSPort. This allows everybody on your local network to use your machine as a proxy. Make sure this is what you wanted.
Dec 13 01:00:05.171 [notice] You configured a non-loopback address '10.137.0.25:9040' for TransPort. This allows everybody on your local network to use your machine as a proxy. Make sure this is what you wanted.
Configuration was valid
tor-verify-rc=0
[rc=0]
2026-12-13T01:00:09Z [test-gw] Bootstrapped 0% (starting): Starting
2026-12-13T01:00:19Z [test-gw] Bootstrapped 25% (requesting_status): Asking for networkstatus consensus
2026-12-13T01:00:30Z [test-gw] Bootstrapped 25% (requesting_status): Asking for networkstatus consensus
2026-12-13T01:00:41Z [test-gw] Bootstrapped 25% (requesting_status): Asking for networkstatus consensus
2026-12-13T01:00:51Z [test-gw] Bootstrapped 25% (requesting_status): Asking for networkstatus consensus
2026-12-13T01:01:02Z [test-gw] Bootstrapped 25% (requesting_status): Asking for networkstatus consensus
2026-12-13T01:01:13Z [test-gw] Bootstrapped 25% (requesting_status): Asking for networkstatus consensus
2026-12-13T01:01:23Z [test-gw] Bootstrapped 25% (requesting_status): Asking for networkstatus consensus
2026-12-13T01:01:34Z [test-gw] Bootstrapped 25% (requesting_status): Asking for networkstatus consensus
2026-12-13T01:01:45Z [test-gw] Bootstrapped 25% (requesting_status): Asking for networkstatus consensus
2026-12-13T01:01:56Z [test-gw] Bootstrapped 100% (done): Done
-rw-r--r-- 1 root root 78K Dec 13 01:02 /root/e2e/screens/tcp7-head-2-panel-bridges.png
[test-gw:user]$ pkill -f tor-control-panel || true
pkill: killing pid 6210 failed: Operation not permitted
pkill: killing pid 6214 failed: Operation not permitted
pkill: killing pid 6224 failed: Operation not permitted
pkill: killing pid 6233 failed: Operation not permitted
pkill: killing pid 7029 failed: Operation not permitted
[rc=0]
[test-gw:root]$ if [ -f /root/40_tcp.orig ]; then cp -a /root/40_tcp.orig /usr/local/etc/torrc.d/40_tor_control_panel.conf; else rm -f /usr/local/etc/torrc.d/40_tor_control_panel.conf; fi; systemctl restart tor@default
[rc=0]
2026-12-13T01:02:07Z [test-gw] Bootstrapped 100% (done): Done
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5114cceb12bfd690c00efb311ea8ca695a8df825/proofs/Kicksecure__tor-control-panel__7/logs/regression-gui-and-obfs4.log

</details>

<details><summary>Parser check: tcpl_parse_torrc() on base and head</summary>

```text
$ head_sha=7d03d4939c58025b560c9d8c13d405c05b858ff0
bash -n tcp-write-torrc: OK
base valid_obfs4: ACCEPTED
base valid_snowflake: ACCEPTED
base short_plugin: ACCEPTED
base injected_exec: ACCEPTED
head valid_obfs4: ACCEPTED
head valid_snowflake: ACCEPTED
head short_plugin: Insufficient arguments for ClientTransportPlugin!
head injected_exec: Unexpected ClientTransportPlugin line for 'snowflake'!
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5114cceb12bfd690c00efb311ea8ca695a8df825/proofs/Kicksecure__tor-control-panel__7/logs/unit-ci.log

</details>

Written with AI assistance.
