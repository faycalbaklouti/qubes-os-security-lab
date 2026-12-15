`parse_config_file()` doesn't reset `current_stream_stdin` when a new `[action:...]` section starts, so `StreamStdin=true` on one action carries over to the following actions in the same file that don't set it. Those actions then pass the caller's stdin to their command. Duplicate `StreamStdin` keys in one action are also accepted, and the last one wins.

This resets `current_stream_stdin` at each section and rejects a second `StreamStdin` key with the same "Multiple ... keys" error the parser already returns for `AuthorizedUsers`, `AuthorizedGroups`, `TargetUser` and `TargetGroup`. Like those errors, it fails the config load, so `privleapd` doesn't start until the file is fixed.

Fixes #11

Key lines from the live runs (full traces below):

```text
# [action:l5-first] has StreamStdin=true; [action:l5-second] runs /usr/bin/cat without it
# base f78dcfdd
leaprun l5-second rc=0 output=[L5-STDIN-BLEED-MARKER]
# head 643255e8
leaprun l5-second rc=0 output=[]

# [action:l5-dup] has StreamStdin=false, then StreamStdin=true
# base f78dcfdd: privleapd active
leaprun l5-dup rc=0 output=[L5-DUP-STDIN-MARKER]
# head 643255e8
parse_config_file: ERROR: Error parsing config: '/etc/privleap/conf.d/l5-dup.conf:5:error:Multiple 'StreamStdin' keys in action 'l5-dup''
main: CRITICAL: Failed initial config load!
```

Tested on Qubes OS 4.3.2 in a nested KVM lab (KSM on at the outer host; functional checks only). `privleap` `3:7.2-1` `.deb` packages built from base `f78dcfdd` and this PR's head `643255e8` were installed in `whonix-workstation-18` and `whonix-gateway-18` clones (Whonix 18, Debian 13.5). On the head build, with the test files removed, `privleapd` started again, and the shipped `anondate-verified-only-has-consensus` and `anondate-verified-only-current-time-in-valid-range` actions returned 0 through `leaprun` on the gateway. A direct `parse_config_file()` check on both trees gives the same results (log in the proof). The package's autopkgtest suite wasn't used as a gate: it had unrelated timeouts on both base and head in an earlier run.

Full end-to-end record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a7940bf6b4c5fe9b9ea256fd90e29695378ef20e/proofs/Kicksecure__privleap__12/README.md

Full traces of the runs above (verbatim; lab host names removed):

<details><summary>Before: base f78dcfdd DEB, privleapd + leaprun</summary>

```text
=== Kicksecure/privleap#12 (base) 2026-12-13T00:42:02Z ===
dom0 boot_id: 4d6f005e-c18b-4773-b40e-82a531d9513a
PR head SHA: 643255e82a77467a41b7dd6b390fceb066862595 (base: f78dcfdd585f6f90ef8b32133967a98afaa90ba3)
6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
[test-ws:root]$ dpkg -l privleap; sha256sum /usr/lib/python3/dist-packages/privleap/privleap.py
Desired=Unknown/Install/Remove/Purge/Hold
| Status=Not/Inst/Conf-files/Unpacked/halF-conf/Half-inst/trig-aWait/Trig-pend
|/ Err?=(none)/Reinst-required (Status,Err: uppercase=bad)
||/ Name           Version      Architecture Description
+++-==============-============-============-======================================
ii  privleap       3:7.2-1      all          Limited privilege escalation framework
bac5aa8766c7aea22a92199dd48c22751adaa02bfc8c731ecb7ea45f9bf81276  /usr/lib/python3/dist-packages/privleap/privleap.py
[rc=0]
--- Case A: two sections where only first sets StreamStdin=true:
[test-ws:root]$ cat > /etc/privleap/conf.d/l5-stdin.conf << "EOF"
[action:l5-first]
Command=/usr/bin/true
AuthorizedUsers=user
StreamStdin=true

[action:l5-second]
Command=/usr/bin/cat
AuthorizedUsers=user
EOF
cat /etc/privleap/conf.d/l5-stdin.conf
systemctl restart privleapd
sleep 2
systemctl is-active privleapd
[action:l5-first]
Command=/usr/bin/true
AuthorizedUsers=user
StreamStdin=true

[action:l5-second]
Command=/usr/bin/cat
AuthorizedUsers=user
active
[rc=0]
[test-ws:root]$ su - user -c 'out=$(printf "L5-STDIN-BLEED-MARKER\n" | timeout 20 leaprun l5-second 2>&1); rc=$?; echo "leaprun l5-second rc=$rc output=[$out]"'
leaprun l5-second rc=0 output=[L5-STDIN-BLEED-MARKER]
[rc=0]
--- Case B: duplicate StreamStdin keys in a single action:
[test-ws:root]$ rm -f /etc/privleap/conf.d/l5-stdin.conf
cat > /etc/privleap/conf.d/l5-dup.conf << "EOF"
[action:l5-dup]
Command=/usr/bin/cat
AuthorizedUsers=user
StreamStdin=false
StreamStdin=true
EOF
cat /etc/privleap/conf.d/l5-dup.conf
TS_PL="$(date "+%F %T")"
systemctl restart privleapd
sleep 2
systemctl is-active privleapd
journalctl -u privleapd --no-pager --since "$TS_PL" -o cat
[action:l5-dup]
Command=/usr/bin/cat
AuthorizedUsers=user
StreamStdin=false
StreamStdin=true
active
destroy_comm_socket: INFO: Successfully destroyed comm socket for account 'user'
handle_control_destroy_msg: INFO: Handled DESTROY message for account 'user', socket destroyed
destroy_comm_socket: INFO: Refusing to destroy comm socket for persistent account 'root'
handle_control_destroy_msg: INFO: Handled DESTROY message for account 'root', account is persistent, so socket not destroyed
Stopping privleapd.service - privleap - Limited Privilege Escalation Framework...
privleapd.service: Deactivated successfully.
Stopped privleapd.service - privleap - Limited Privilege Escalation Framework.
Starting privleapd.service - privleap - Limited Privilege Escalation Framework...
parse_config_files: INFO: Config directory '/usr/local/etc/privleap/conf.d' does not exist, skipping.
Started privleapd.service - privleap - Limited Privilege Escalation Framework.
handle_control_create_msg: INFO: Handled CREATE message for account 'root', socket already exists
handle_control_create_msg: INFO: Handled CREATE message for account 'user', socket created
[rc=0]
[test-ws:root]$ su - user -c 'out=$(printf "L5-DUP-STDIN-MARKER\n" | timeout 20 leaprun l5-dup 2>&1); rc=$?; echo "leaprun l5-dup rc=$rc output=[$out]"'
leaprun l5-dup rc=0 output=[L5-DUP-STDIN-MARKER]
[rc=0]
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a7940bf6b4c5fe9b9ea256fd90e29695378ef20e/proofs/Kicksecure__privleap__12/logs/before-base.log

</details>

<details><summary>After: head 643255e8 DEB, privleapd + leaprun</summary>

```text
=== Kicksecure/privleap#12 (head) 2026-12-13T00:54:49Z ===
dom0 boot_id: 4d6f005e-c18b-4773-b40e-82a531d9513a
PR head SHA: 643255e82a77467a41b7dd6b390fceb066862595 (base: f78dcfdd585f6f90ef8b32133967a98afaa90ba3)
6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
[test-ws:root]$ dpkg -l privleap; sha256sum /usr/lib/python3/dist-packages/privleap/privleap.py
Desired=Unknown/Install/Remove/Purge/Hold
| Status=Not/Inst/Conf-files/Unpacked/halF-conf/Half-inst/trig-aWait/Trig-pend
|/ Err?=(none)/Reinst-required (Status,Err: uppercase=bad)
||/ Name           Version      Architecture Description
+++-==============-============-============-======================================
ii  privleap       3:7.2-1      all          Limited privilege escalation framework
9eaf5bda18bd030aa9a2cc91e235971fb62b942776cd4f98fbb444e076558653  /usr/lib/python3/dist-packages/privleap/privleap.py
[rc=0]
--- Case A: two sections where only first sets StreamStdin=true:
[test-ws:root]$ cat > /etc/privleap/conf.d/l5-stdin.conf << "EOF"
[action:l5-first]
Command=/usr/bin/true
AuthorizedUsers=user
StreamStdin=true

[action:l5-second]
Command=/usr/bin/cat
AuthorizedUsers=user
EOF
cat /etc/privleap/conf.d/l5-stdin.conf
systemctl restart privleapd
sleep 2
systemctl is-active privleapd
[action:l5-first]
Command=/usr/bin/true
AuthorizedUsers=user
StreamStdin=true

[action:l5-second]
Command=/usr/bin/cat
AuthorizedUsers=user
active
[rc=0]
[test-ws:user]$ out=$(printf "L5-STDIN-BLEED-MARKER\n" | timeout 20 leaprun l5-second 2>&1); rc=$?; echo "leaprun l5-second rc=$rc output=[$out]"
leaprun l5-second rc=0 output=[]
[rc=0]
--- Case B: duplicate StreamStdin keys in a single action:
[test-ws:root]$ rm -f /etc/privleap/conf.d/l5-stdin.conf
cat > /etc/privleap/conf.d/l5-dup.conf << "EOF"
[action:l5-dup]
Command=/usr/bin/cat
AuthorizedUsers=user
StreamStdin=false
StreamStdin=true
EOF
cat /etc/privleap/conf.d/l5-dup.conf
TS_PL="$(date "+%F %T")"
systemctl restart privleapd
sleep 2
systemctl is-active privleapd
journalctl -u privleapd --no-pager --since "$TS_PL" -o cat
[action:l5-dup]
Command=/usr/bin/cat
AuthorizedUsers=user
StreamStdin=false
StreamStdin=true
Job for privleapd.service failed because the control process exited with error code.
See "systemctl status privleapd.service" and "journalctl -xeu privleapd.service" for details.
failed
destroy_comm_socket: INFO: Refusing to destroy comm socket for persistent account 'root'
handle_control_destroy_msg: INFO: Handled DESTROY message for account 'root', account is persistent, so socket not destroyed
destroy_comm_socket: INFO: Successfully destroyed comm socket for account 'user'
handle_control_destroy_msg: INFO: Handled DESTROY message for account 'user', socket destroyed
Stopping privleapd.service - privleap - Limited Privilege Escalation Framework...
privleapd.service: Deactivated successfully.
Stopped privleapd.service - privleap - Limited Privilege Escalation Framework.
Starting privleapd.service - privleap - Limited Privilege Escalation Framework...
parse_config_files: INFO: Config directory '/usr/local/etc/privleap/conf.d' does not exist, skipping.
parse_config_file: ERROR: Error parsing config: '/etc/privleap/conf.d/l5-dup.conf:5:error:Multiple 'StreamStdin' keys in action 'l5-dup''
main: CRITICAL: Failed initial config load!
privleapd.service: Main process exited, code=exited, status=1/FAILURE
privleapd.service: Failed with result 'exit-code'.
Failed to start privleapd.service - privleap - Limited Privilege Escalation Framework.
privleapd.service: Scheduled restart job, restart counter is at 1.
Starting privleapd.service - privleap - Limited Privilege Escalation Framework...
parse_config_files: INFO: Config directory '/usr/local/etc/privleap/conf.d' does not exist, skipping.
parse_config_file: ERROR: Error parsing config: '/etc/privleap/conf.d/l5-dup.conf:5:error:Multiple 'StreamStdin' keys in action 'l5-dup''
main: CRITICAL: Failed initial config load!
privleapd.service: Main process exited, code=exited, status=1/FAILURE
privleapd.service: Failed with result 'exit-code'.
Failed to start privleapd.service - privleap - Limited Privilege Escalation Framework.
privleapd.service: Scheduled restart job, restart counter is at 2.
privleapd.service: Start request repeated too quickly.
privleapd.service: Failed with result 'exit-code'.
Failed to start privleapd.service - privleap - Limited Privilege Escalation Framework.
[rc=0]
[test-ws:user]$ out=$(printf "L5-DUP-STDIN-MARKER\n" | timeout 20 leaprun l5-dup 2>&1); rc=$?; echo "leaprun l5-dup rc=$rc output=[$out]"
leaprun l5-dup rc=1 output=[ERROR: Could not connect to privleapd!]
[rc=0]
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a7940bf6b4c5fe9b9ea256fd90e29695378ef20e/proofs/Kicksecure__privleap__12/logs/after-head.log

</details>

<details><summary>Regression on head: privleapd restart and the shipped anondate actions</summary>

```text
=== Kicksecure/privleap#12 (head) 2026-12-13T00:54:49Z ===
dom0 boot_id: 4d6f005e-c18b-4773-b40e-82a531d9513a
PR head SHA: 643255e82a77467a41b7dd6b390fceb066862595 (base: f78dcfdd585f6f90ef8b32133967a98afaa90ba3)
6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
[test-ws:root]$ dpkg -l privleap; sha256sum /usr/lib/python3/dist-packages/privleap/privleap.py
Desired=Unknown/Install/Remove/Purge/Hold
| Status=Not/Inst/Conf-files/Unpacked/halF-conf/Half-inst/trig-aWait/Trig-pend
|/ Err?=(none)/Reinst-required (Status,Err: uppercase=bad)
||/ Name           Version      Architecture Description
+++-==============-============-============-======================================
ii  privleap       3:7.2-1      all          Limited privilege escalation framework
9eaf5bda18bd030aa9a2cc91e235971fb62b942776cd4f98fbb444e076558653  /usr/lib/python3/dist-packages/privleap/privleap.py

--- Cleanup and normal-use regression (real systemcheck privleap actions):
[test-ws:root]$ rm -f /etc/privleap/conf.d/l5-dup.conf /etc/privleap/conf.d/l5-stdin.conf; systemctl restart privleapd; sleep 2; systemctl is-active privleapd
active
[rc=0]
[test-gw:root]$ su - user -c 'for act in anondate-verified-only-has-consensus anondate-verified-only-current-time-in-valid-range; do out=$(timeout 30 leaprun "$act" 2>&1); echo "leaprun $act rc=$? out=[$out]"; done'
leaprun anondate-verified-only-has-consensus rc=0 out=[]
leaprun anondate-verified-only-current-time-in-valid-range rc=0 out=[]
[rc=0]
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a7940bf6b4c5fe9b9ea256fd90e29695378ef20e/proofs/Kicksecure__privleap__12/logs/regression-actions.log

</details>

Written with AI assistance.
