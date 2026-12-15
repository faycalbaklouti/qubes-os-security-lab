<details><summary>Before: signed qubes-core-dom0 4.3.53</summary>

```text
### arm stock  [2026-12-14T18:03:11Z]
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
1fd6ff5b2baa904a08aa837a6aedb704d6cf32261f8ab42389c8ebb93f3aaf43  /etc/qubes/policy.d/90-default.policy
17:# WARNING: The qubes.ConnectTCP service is dangerous and allows any
21:# Example of policy: qubes.ConnectTCP +22 mytcp-client @default allow target=mytcp-server
22:qubes.ConnectTCP        *           @anyvm          @anyvm      deny

### 1: no rule for qubes.ConnectUDP besides the default policy  [2026-12-14T18:03:11Z]
$ qvm-connect-udp 1053:server:53
DNS www.qubes-os.org -> no answer (timeout)
DNS example.org -> no answer (timeout)
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to server:53
Request refused
qvm-connect-udp: qubes.ConnectUDP+53 was refused

### 2: late wildcard, 95-test-wildcard.policy: qubes.ConnectUDP * @anyvm @anyvm allow  [2026-12-14T18:03:23Z]
$ qvm-connect-udp 1053:server:53
DNS www.qubes-os.org -> answer, id ok A 192.0.2.80
DNS example.org -> answer, id ok A 192.0.2.80
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to server:53

### 3: the form of the example, 30-test-udp.policy: qubes.ConnectUDP +53 client @default allow target=server  [2026-12-14T18:03:26Z]
$ qvm-connect-udp 1053::53
DNS www.qubes-os.org -> answer, id ok A 192.0.2.80
DNS example.org -> answer, id ok A 192.0.2.80
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to @default:53

### 3b: the same rule, 200 queries in a row  [2026-12-14T18:03:28Z]
answered with matching id: 200/200

### 4: a port outside that rule (+5353)  [2026-12-14T18:03:33Z]
$ qvm-connect-udp 1054::5353
DNS www.qubes-os.org -> no answer (timeout)
DNS example.org -> no answer (timeout)
[forwarder log]
Forwarding UDP 127.0.0.1:1054 to @default:5353
Request refused
qvm-connect-udp: qubes.ConnectUDP+5353 was refused

### 4b: the late wildcard again, with the earlier +53 rule still in place  [2026-12-14T18:03:46Z]
$ qvm-connect-udp 1053::53
DNS www.qubes-os.org -> answer, id ok A 192.0.2.80
DNS example.org -> answer, id ok A 192.0.2.80
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to @default:53
$ qvm-connect-udp 1054:server:5353 (nothing listens on 5353: a refusal and a silent port both give no answer; the log line tells them apart)
DNS www.qubes-os.org -> no answer (timeout)
DNS example.org -> no answer (timeout)
[forwarder log]
Forwarding UDP 127.0.0.1:1054 to server:5353

### 5: qvm-connect-tcp with its own rule: qubes.ConnectTCP +2222 client server allow  [2026-12-14T18:04:00Z]
tcp-ok

### 5b: qubes.ConnectTCP without a rule for the port (+2223)  [2026-12-14T18:04:03Z]
Request refused
qrexec-client-vm exit code: 126

### end stock  [2026-12-14T18:04:03Z]
```

</details>

<details><summary>After: qubes-core-dom0 4.3.53 rebuilt with the commit</summary>

```text
### arm patched  [2026-12-14T18:04:07Z]
qubes-core-dom0-4.3.53-1.pr997.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
5513382c2088be231739b30e0663bb29f3b91ed71e33122a869291273c555f9e  /etc/qubes/policy.d/90-default.policy
17:# WARNING: The qubes.ConnectTCP service is dangerous and allows any
21:# Example of policy: qubes.ConnectTCP +22 mytcp-client @default allow target=mytcp-server
22:qubes.ConnectTCP        *           @anyvm          @anyvm      deny
24:# WARNING: qubes.ConnectUDP has similar risks as qubes.ConnectTCP
25:# Example of policy: qubes.ConnectUDP +53 myudp-client @default allow target=myudp-server
26:qubes.ConnectUDP        *           @anyvm          @anyvm      deny

### 1: no rule for qubes.ConnectUDP besides the default policy  [2026-12-14T18:04:07Z]
$ qvm-connect-udp 1053:server:53
DNS www.qubes-os.org -> no answer (timeout)
DNS example.org -> no answer (timeout)
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to server:53
Request refused
qvm-connect-udp: qubes.ConnectUDP+53 was refused

### 2: late wildcard, 95-test-wildcard.policy: qubes.ConnectUDP * @anyvm @anyvm allow  [2026-12-14T18:04:20Z]
$ qvm-connect-udp 1053:server:53
DNS www.qubes-os.org -> no answer (timeout)
DNS example.org -> no answer (timeout)
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to server:53
Request refused
qvm-connect-udp: qubes.ConnectUDP+53 was refused

### 3: the form of the example, 30-test-udp.policy: qubes.ConnectUDP +53 client @default allow target=server  [2026-12-14T18:04:32Z]
$ qvm-connect-udp 1053::53
DNS www.qubes-os.org -> answer, id ok A 192.0.2.80
DNS example.org -> answer, id ok A 192.0.2.80
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to @default:53

### 3b: the same rule, 200 queries in a row  [2026-12-14T18:04:34Z]
answered with matching id: 200/200

### 4: a port outside that rule (+5353)  [2026-12-14T18:04:39Z]
$ qvm-connect-udp 1054::5353
DNS www.qubes-os.org -> no answer (timeout)
DNS example.org -> no answer (timeout)
[forwarder log]
Forwarding UDP 127.0.0.1:1054 to @default:5353
Request refused
qvm-connect-udp: qubes.ConnectUDP+5353 was refused

### 4b: the late wildcard again, with the earlier +53 rule still in place  [2026-12-14T18:04:52Z]
$ qvm-connect-udp 1053::53
DNS www.qubes-os.org -> answer, id ok A 192.0.2.80
DNS example.org -> answer, id ok A 192.0.2.80
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to @default:53
$ qvm-connect-udp 1054:server:5353 (nothing listens on 5353: a refusal and a silent port both give no answer; the log line tells them apart)
DNS www.qubes-os.org -> no answer (timeout)
DNS example.org -> no answer (timeout)
[forwarder log]
Forwarding UDP 127.0.0.1:1054 to server:5353
Request refused
qvm-connect-udp: qubes.ConnectUDP+5353 was refused

### 5: qvm-connect-tcp with its own rule: qubes.ConnectTCP +2222 client server allow  [2026-12-14T18:05:06Z]
tcp-ok

### 5b: qubes.ConnectTCP without a rule for the port (+2223)  [2026-12-14T18:05:09Z]
Request refused
qrexec-client-vm exit code: 126

### end patched  [2026-12-14T18:05:09Z]
```

</details>

<details><summary>Reverted: the signed package again</summary>

```text
### arm reverted  [2026-12-14T18:05:13Z]
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
1fd6ff5b2baa904a08aa837a6aedb704d6cf32261f8ab42389c8ebb93f3aaf43  /etc/qubes/policy.d/90-default.policy
17:# WARNING: The qubes.ConnectTCP service is dangerous and allows any
21:# Example of policy: qubes.ConnectTCP +22 mytcp-client @default allow target=mytcp-server
22:qubes.ConnectTCP        *           @anyvm          @anyvm      deny

### 1: no rule for qubes.ConnectUDP besides the default policy  [2026-12-14T18:05:13Z]
$ qvm-connect-udp 1053:server:53
DNS www.qubes-os.org -> no answer (timeout)
DNS example.org -> no answer (timeout)
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to server:53
Request refused
qvm-connect-udp: qubes.ConnectUDP+53 was refused

### 2: late wildcard, 95-test-wildcard.policy: qubes.ConnectUDP * @anyvm @anyvm allow  [2026-12-14T18:05:26Z]
$ qvm-connect-udp 1053:server:53
DNS www.qubes-os.org -> answer, id ok A 192.0.2.80
DNS example.org -> answer, id ok A 192.0.2.80
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to server:53

### 3: the form of the example, 30-test-udp.policy: qubes.ConnectUDP +53 client @default allow target=server  [2026-12-14T18:05:28Z]
$ qvm-connect-udp 1053::53
DNS www.qubes-os.org -> answer, id ok A 192.0.2.80
DNS example.org -> answer, id ok A 192.0.2.80
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to @default:53

### 3b: the same rule, 200 queries in a row  [2026-12-14T18:05:30Z]
answered with matching id: 200/200

### 4: a port outside that rule (+5353)  [2026-12-14T18:05:36Z]
$ qvm-connect-udp 1054::5353
DNS www.qubes-os.org -> no answer (timeout)
DNS example.org -> no answer (timeout)
[forwarder log]
Forwarding UDP 127.0.0.1:1054 to @default:5353
Request refused
qvm-connect-udp: qubes.ConnectUDP+5353 was refused

### 4b: the late wildcard again, with the earlier +53 rule still in place  [2026-12-14T18:05:48Z]
$ qvm-connect-udp 1053::53
DNS www.qubes-os.org -> answer, id ok A 192.0.2.80
DNS example.org -> answer, id ok A 192.0.2.80
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to @default:53
$ qvm-connect-udp 1054:server:5353 (nothing listens on 5353: a refusal and a silent port both give no answer; the log line tells them apart)
DNS www.qubes-os.org -> no answer (timeout)
DNS example.org -> no answer (timeout)
[forwarder log]
Forwarding UDP 127.0.0.1:1054 to server:5353

### 5: qvm-connect-tcp with its own rule: qubes.ConnectTCP +2222 client server allow  [2026-12-14T18:06:03Z]
tcp-ok

### 5b: qubes.ConnectTCP without a rule for the port (+2223)  [2026-12-14T18:06:05Z]
Request refused
qrexec-client-vm exit code: 126

### end reverted  [2026-12-14T18:06:05Z]
```

</details>

<details><summary>Policy parser run: main, with the commit, after a revert</summary>

```text
# Policy evaluation with qrexec's own parser (qrexec.policy.parser, qubes-core-qrexec af10573 (2026-12-07)), three arms
# main = qubes-rpc-policy/90-default.policy of qubes-core-admin main a9419362
# change = the same file at commit e3e4525e (tree 0a3e698ab6af4112d8b9b214e3daf44ae83248a9)
# reverted = the file after "git revert" of that commit (the tree is then the tree of main again)
# Script: policy_eval.py, driver policy-arms.sh. Fedora 41 container, Python 3.13.9. 2026-12-14T19:50:59.159Z
##### arm: main (1fd6ff5b2baa904a)
## no other policy file
  qubes.ConnectUDP+53 client -> server: denied (no matching rule found)
  qubes.ConnectUDP+53 client -> @default: denied (no matching rule found)
  qubes.ConnectUDP+5353 client -> server: denied (no matching rule found)
  qubes.ConnectUDP+ client -> server: denied (no matching rule found)
  qubes.ConnectUDP+53 client -> dom0: denied (no matching rule found)
  qubes.ConnectTCP+22 client -> server: denied (denied by policy 90-default.policy:22)
## late wildcard allow for the service
  + 95-test.policy: qubes.ConnectUDP * @anyvm @anyvm allow
  qubes.ConnectUDP+53 client -> server: AllowResolution (target server) by 95-test.policy:1
  qubes.ConnectUDP+53 client -> @default: denied (policy define 'allow' action at 95-test.policy:1 but no target is specified by caller or policy)
  qubes.ConnectUDP+5353 client -> server: AllowResolution (target server) by 95-test.policy:1
  qubes.ConnectUDP+ client -> server: AllowResolution (target server) by 95-test.policy:1
  qubes.ConnectUDP+53 client -> dom0: denied (no matching rule found)
  qubes.ConnectTCP+22 client -> server: denied (denied by policy 90-default.policy:22)
## late wildcard allow for every service
  + 95-test.policy: * * @anyvm @anyvm allow
  qubes.ConnectUDP+53 client -> server: AllowResolution (target server) by 95-test.policy:1
  qubes.ConnectUDP+53 client -> @default: denied (policy define 'allow' action at 95-test.policy:1 but no target is specified by caller or policy)
  qubes.ConnectUDP+5353 client -> server: AllowResolution (target server) by 95-test.policy:1
  qubes.ConnectUDP+ client -> server: AllowResolution (target server) by 95-test.policy:1
  qubes.ConnectUDP+53 client -> dom0: denied (no matching rule found)
  qubes.ConnectTCP+22 client -> server: denied (denied by policy 90-default.policy:22)
## the example lines of the file itself, as they stand
  + 30-example.policy: qubes.ConnectTCP +22 mytcp-client @default allow target=mytcp-server
  (the file has no example for qubes.ConnectUDP)
  qubes.ConnectTCP+22 mytcp-client -> @default: AllowResolution (target mytcp-server) by 30-example.policy:1
## earlier allow naming the target, and a late wildcard
  + 30-test.policy: qubes.ConnectUDP +53 client server allow
  + 95-test.policy: qubes.ConnectUDP * @anyvm @anyvm allow
  qubes.ConnectUDP+53 client -> server: AllowResolution (target server) by 30-test.policy:1
  qubes.ConnectUDP+53 client -> @default: denied (policy define 'allow' action at 95-test.policy:1 but no target is specified by caller or policy)
  qubes.ConnectUDP+5353 client -> server: AllowResolution (target server) by 95-test.policy:1
  qubes.ConnectUDP+ client -> server: AllowResolution (target server) by 95-test.policy:1
  qubes.ConnectUDP+53 client -> dom0: denied (no matching rule found)
  qubes.ConnectTCP+22 client -> server: denied (denied by policy 90-default.policy:22)
## late rule that names dom0
  + 95-test.policy: qubes.ConnectUDP * @anyvm dom0 allow
  qubes.ConnectUDP+53 client -> server: denied (no matching rule found)
  qubes.ConnectUDP+53 client -> @default: denied (no matching rule found)
  qubes.ConnectUDP+5353 client -> server: denied (no matching rule found)
  qubes.ConnectUDP+ client -> server: denied (no matching rule found)
  qubes.ConnectUDP+53 client -> dom0: AllowResolution (target dom0) by 95-test.policy:1
  qubes.ConnectTCP+22 client -> server: denied (denied by policy 90-default.policy:22)
##### arm: change (5513382c2088be23)
## no other policy file
  qubes.ConnectUDP+53 client -> server: denied (denied by policy 90-default.policy:26)
  qubes.ConnectUDP+53 client -> @default: denied (denied by policy 90-default.policy:26)
  qubes.ConnectUDP+5353 client -> server: denied (denied by policy 90-default.policy:26)
  qubes.ConnectUDP+ client -> server: denied (denied by policy 90-default.policy:26)
  qubes.ConnectUDP+53 client -> dom0: denied (no matching rule found)
  qubes.ConnectTCP+22 client -> server: denied (denied by policy 90-default.policy:22)
## late wildcard allow for the service
  + 95-test.policy: qubes.ConnectUDP * @anyvm @anyvm allow
  qubes.ConnectUDP+53 client -> server: denied (denied by policy 90-default.policy:26)
  qubes.ConnectUDP+53 client -> @default: denied (denied by policy 90-default.policy:26)
  qubes.ConnectUDP+5353 client -> server: denied (denied by policy 90-default.policy:26)
  qubes.ConnectUDP+ client -> server: denied (denied by policy 90-default.policy:26)
  qubes.ConnectUDP+53 client -> dom0: denied (no matching rule found)
  qubes.ConnectTCP+22 client -> server: denied (denied by policy 90-default.policy:22)
## late wildcard allow for every service
  + 95-test.policy: * * @anyvm @anyvm allow
  qubes.ConnectUDP+53 client -> server: denied (denied by policy 90-default.policy:26)
  qubes.ConnectUDP+53 client -> @default: denied (denied by policy 90-default.policy:26)
  qubes.ConnectUDP+5353 client -> server: denied (denied by policy 90-default.policy:26)
  qubes.ConnectUDP+ client -> server: denied (denied by policy 90-default.policy:26)
  qubes.ConnectUDP+53 client -> dom0: denied (no matching rule found)
  qubes.ConnectTCP+22 client -> server: denied (denied by policy 90-default.policy:22)
## the example lines of the file itself, as they stand
  + 30-example.policy: qubes.ConnectTCP +22 mytcp-client @default allow target=mytcp-server
  + 30-example.policy: qubes.ConnectUDP +53 myudp-client @default allow target=myudp-server
  qubes.ConnectTCP+22 mytcp-client -> @default: AllowResolution (target mytcp-server) by 30-example.policy:1
  qubes.ConnectUDP+53 myudp-client -> @default: AllowResolution (target myudp-server) by 30-example.policy:2
## earlier allow naming the target, and a late wildcard
  + 30-test.policy: qubes.ConnectUDP +53 client server allow
  + 95-test.policy: qubes.ConnectUDP * @anyvm @anyvm allow
  qubes.ConnectUDP+53 client -> server: AllowResolution (target server) by 30-test.policy:1
  qubes.ConnectUDP+53 client -> @default: denied (denied by policy 90-default.policy:26)
  qubes.ConnectUDP+5353 client -> server: denied (denied by policy 90-default.policy:26)
  qubes.ConnectUDP+ client -> server: denied (denied by policy 90-default.policy:26)
  qubes.ConnectUDP+53 client -> dom0: denied (no matching rule found)
  qubes.ConnectTCP+22 client -> server: denied (denied by policy 90-default.policy:22)
## late rule that names dom0
  + 95-test.policy: qubes.ConnectUDP * @anyvm dom0 allow
  qubes.ConnectUDP+53 client -> server: denied (denied by policy 90-default.policy:26)
  qubes.ConnectUDP+53 client -> @default: denied (denied by policy 90-default.policy:26)
  qubes.ConnectUDP+5353 client -> server: denied (denied by policy 90-default.policy:26)
  qubes.ConnectUDP+ client -> server: denied (denied by policy 90-default.policy:26)
  qubes.ConnectUDP+53 client -> dom0: AllowResolution (target dom0) by 95-test.policy:1
  qubes.ConnectTCP+22 client -> server: denied (denied by policy 90-default.policy:22)
##### arm: reverted (1fd6ff5b2baa904a)
## no other policy file
  qubes.ConnectUDP+53 client -> server: denied (no matching rule found)
  qubes.ConnectUDP+53 client -> @default: denied (no matching rule found)
  qubes.ConnectUDP+5353 client -> server: denied (no matching rule found)
  qubes.ConnectUDP+ client -> server: denied (no matching rule found)
  qubes.ConnectUDP+53 client -> dom0: denied (no matching rule found)
  qubes.ConnectTCP+22 client -> server: denied (denied by policy 90-default.policy:22)
## late wildcard allow for the service
  + 95-test.policy: qubes.ConnectUDP * @anyvm @anyvm allow
  qubes.ConnectUDP+53 client -> server: AllowResolution (target server) by 95-test.policy:1
  qubes.ConnectUDP+53 client -> @default: denied (policy define 'allow' action at 95-test.policy:1 but no target is specified by caller or policy)
  qubes.ConnectUDP+5353 client -> server: AllowResolution (target server) by 95-test.policy:1
  qubes.ConnectUDP+ client -> server: AllowResolution (target server) by 95-test.policy:1
  qubes.ConnectUDP+53 client -> dom0: denied (no matching rule found)
  qubes.ConnectTCP+22 client -> server: denied (denied by policy 90-default.policy:22)
## late wildcard allow for every service
  + 95-test.policy: * * @anyvm @anyvm allow
  qubes.ConnectUDP+53 client -> server: AllowResolution (target server) by 95-test.policy:1
  qubes.ConnectUDP+53 client -> @default: denied (policy define 'allow' action at 95-test.policy:1 but no target is specified by caller or policy)
  qubes.ConnectUDP+5353 client -> server: AllowResolution (target server) by 95-test.policy:1
  qubes.ConnectUDP+ client -> server: AllowResolution (target server) by 95-test.policy:1
  qubes.ConnectUDP+53 client -> dom0: denied (no matching rule found)
  qubes.ConnectTCP+22 client -> server: denied (denied by policy 90-default.policy:22)
## the example lines of the file itself, as they stand
  + 30-example.policy: qubes.ConnectTCP +22 mytcp-client @default allow target=mytcp-server
  (the file has no example for qubes.ConnectUDP)
  qubes.ConnectTCP+22 mytcp-client -> @default: AllowResolution (target mytcp-server) by 30-example.policy:1
## earlier allow naming the target, and a late wildcard
  + 30-test.policy: qubes.ConnectUDP +53 client server allow
  + 95-test.policy: qubes.ConnectUDP * @anyvm @anyvm allow
  qubes.ConnectUDP+53 client -> server: AllowResolution (target server) by 30-test.policy:1
  qubes.ConnectUDP+53 client -> @default: denied (policy define 'allow' action at 95-test.policy:1 but no target is specified by caller or policy)
  qubes.ConnectUDP+5353 client -> server: AllowResolution (target server) by 95-test.policy:1
  qubes.ConnectUDP+ client -> server: AllowResolution (target server) by 95-test.policy:1
  qubes.ConnectUDP+53 client -> dom0: denied (no matching rule found)
  qubes.ConnectTCP+22 client -> server: denied (denied by policy 90-default.policy:22)
## late rule that names dom0
  + 95-test.policy: qubes.ConnectUDP * @anyvm dom0 allow
  qubes.ConnectUDP+53 client -> server: denied (no matching rule found)
  qubes.ConnectUDP+53 client -> @default: denied (no matching rule found)
  qubes.ConnectUDP+5353 client -> server: denied (no matching rule found)
  qubes.ConnectUDP+ client -> server: denied (no matching rule found)
  qubes.ConnectUDP+53 client -> dom0: AllowResolution (target dom0) by 95-test.policy:1
  qubes.ConnectTCP+22 client -> server: denied (denied by policy 90-default.policy:22)
```

</details>
