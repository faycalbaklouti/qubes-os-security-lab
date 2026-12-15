If `qubes-firewall` fails to start in a net qube, `qubes-network` still enables IP forwarding. The qubes behind it then reach the network without their firewall rules, while dom0 keeps showing the rules. This is one case of QubesOS/qubes-issues#2248 (fail closed when a firewall service fails). No qube behind the net qube can cause it: the start has to fail in the net qube itself. So this is a hardening fix, not a security report.

`qubes-firewall.service` is ordered before `qubes-network.service`, but nothing checks that it started. When the daemon exits before it creates its tables, the `qubes-firewall` tables with their drop policy don't exist and forwarded packets aren't filtered per qube. In the test the daemon failed on a missing Python module, like QubesOS/qubes-issues#9238.

With this change `network-proxy-setup.sh` doesn't enable forwarding while `qubes-firewall.service` is failed or waiting for its automatic restart, and `qubes-network.service` retries every 5 s, like `qubes-firewall.service` does. Forwarding comes up by itself once the firewall has started.

Nothing else changes, following QubesOS/qubes-issues#3269: a net qube with the `qubes-firewall` service turned off forwards as before, and so does one where the service was stopped by hand or never started. The check runs only when `qubes-network` starts.

The two-line alternative is `Requires=qubes-firewall.service` in `qubes-network.service`. It keeps forwarding off in the same failure. In the same test it also turned forwarding off on `systemctl stop qubes-firewall` and left it off after `systemctl start qubes-firewall`. After a one-off start failure, forwarding stayed off until `qubes-network` was started by hand. Say if you'd rather have that.

Qubes OS 4.3 is affected (`qubes-core-agent-networking` 4.3.48); the two files are the same on `main`.

### Tested

Qubes OS 4.3.2 nested in KVM. The two changed files were installed over the packaged ones (`qubes-core-agent-networking` 4.3.48) in a clone of the Fedora 44 template; the package wasn't rebuilt and a Debian template wasn't tested. A qube behind a firewall qube has the rules `accept udp 203.0.113.10:9999` and `drop` and sends one allowed and three forbidden packets ten times per second. A third qube upstream of the firewall qube captures what arrives (tcpdump). The start failure is injected by making `import qubesdb` fail in `/usr/bin/qubes-firewall`, so the daemon exits before it creates its tables.

| Arm | Files in the template | Forbidden packets that reached the upstream qube (UDP .77 / UDP .78 / TCP SYN) | Allowed flow | `ip_forward` | `qubes-firewall` tables |
|---|---|---|---|---|---|
| Baseline | stock `qubes-core-agent-networking` 4.3.48-1 | 516 / 516 / 104 in 65.4 s; 426 / 426 / 85 in 47.8 s (2 runs) | 516; 426 | 1 | missing |
| Patched | the two changed files | 0 / 0 / 0 in 44.9 s; 0 / 0 / 0 in 45.8 s (2 runs) | 0; 0 (forwarding off) | 0 | missing |
| Reverted | the stock files again | 417 / 417 / 83 in 45.9 s | 417 | 1 | missing |

With the stock files every forbidden packet passed for as long as the service kept failing. With this PR none passed, and once the service was repaired the allowed flow came back with the rules enforced. With the stock files written back, they passed again.

When only the first start failed, the stock files let a few forbidden packets through before systemd restarted the firewall (4 UDP packets of each kind and one SYN). With this PR none passed and forwarding came up by itself:

```
07:31:28.325835 systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
07:31:28.359543 systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
07:31:28.503519 network-proxy-setup.sh[617]: qubes-firewall has failed, not enabling IP forwarding
07:31:28.509323 systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
07:31:33.043230 systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
07:31:33.044339 systemd[1]: qubes-network.service: Scheduled restart job, restart counter is at 1.
07:31:33.288822 systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
07:31:33.296862 systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
07:31:33.548814 systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
```

Also checked with the changed files, next to the same steps with the stock files:

- a normal boot
- `systemctl restart` and `reload` of `qubes-firewall`
- `kill -9` of the running daemon: the tables stay, nothing forbidden passes, systemd restarts it
- a rule change from dom0
- `systemctl stop` and `start` by hand: forwarding stays on, as before
- `systemctl restart qubes-network` while the firewall is stopped by hand: forwarding comes back, as before
- a net qube with the service turned off: it forwards as before

`Restart=on-failure` on a oneshot unit needs systemd 244 or later; Debian 12 has 252.

Raw logs, captures, every run and the scripts: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c890846c360b84232450759091c5d70cbf8b5130/proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/README.md

<details><summary>Before: stock files, qubes-firewall fails on every start</summary>

runs/f2-stock-always-1/phases.txt

~~~text
run f2-stock-always-1  (client rules: accept udp 203.0.113.10:9999, then drop; tcpdump: 1938 packets in upstream.pcap)
  from (UTC)      secs  allowed  UDP .77  UDP .78  TCP SYN  phase starts with
  06:16:09.513     8.0       77        0        0        0  before: firewall qube running normally, client sending
  06:16:17.531     6.0       12        0        0        0  shutting the firewall qube down
  06:16:23.544    38.0        0        0        0        0  starting the firewall qube (injected qubes-firewall start failure: always)
  06:17:01.555    65.4      516      516      516      104  qvm-start returned rc=0
  06:18:06.928     4.2       38        9        9        1  end of the failure window
  06:18:11.170    12.9      125        0        0        0  repaired: flag removed, qubes-firewall restarted, qubes-network started
  06:18:24.052     4.4       33        0        0        0  observation end
~~~

runs/f2-stock-always-1/fw-state-plus40.txt

~~~text
--- 06:18:05.964 boot_id 79073bfd-31f2-44d2-97cc-68a9401580e8 uptime 99.82 s
qubes-firewall: activating [SubState=auto-restart Result=exit-code NRestarts=9 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: []
Requires=sysinit.target system.slice Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:18:00.903160 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:18:01.072499 e2e-u27v-fw python3[940]: detected unhandled Python exception in '/usr/bin/qubes-firewall'
Dec 14 06:18:01.136980 e2e-u27v-fw qubes-firewall[940]: Traceback (most recent call last):
Dec 14 06:18:01.139467 e2e-u27v-fw qubes-firewall[940]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 06:18:01.139467 e2e-u27v-fw qubes-firewall[940]:     from qubesagent.firewall import main
Dec 14 06:18:01.139467 e2e-u27v-fw qubes-firewall[940]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 06:18:01.139467 e2e-u27v-fw qubes-firewall[940]:     import qubesdb
Dec 14 06:18:01.139467 e2e-u27v-fw qubes-firewall[940]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:18:01.139467 e2e-u27v-fw qubes-firewall[940]:     raise ModuleNotFoundError(
Dec 14 06:18:01.139467 e2e-u27v-fw qubes-firewall[940]:         "No module named 'qubesdb' (u27v injected start failure)", name="qubesdb")
Dec 14 06:18:01.139467 e2e-u27v-fw qubes-firewall[940]: ModuleNotFoundError: No module named 'qubesdb' (u27v injected start failure)
Dec 14 06:18:01.167671 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:18:01.168275 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:18:01.168583 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:18:06.252324 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 10.
Dec 14 06:18:06.257172 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
~~~

</details>

<details><summary>After: the changed files, same failure (two runs)</summary>

runs/f2-final-always/phases.txt

~~~text
run f2-final-always  (client rules: accept udp 203.0.113.10:9999, then drop; tcpdump: 268 packets in upstream.pcap)
  from (UTC)      secs  allowed  UDP .77  UDP .78  TCP SYN  phase starts with
  07:28:08.366     8.0       78        0        0        0  before: firewall qube running normally, client sending
  07:28:16.382     5.9       12        0        0        0  shutting the firewall qube down
  07:28:22.298    44.9        0        0        0        0  starting the firewall qube (injected qubes-firewall start failure: always)
  07:29:07.195    44.9        0        0        0        0  qvm-start returned rc=0
  07:29:52.097     4.2       30        0        0        0  end of the failure window
  07:29:56.293    14.6      130        0        0        0  repaired: flag removed, qubes-firewall restarted, qubes-network started
  07:30:10.878     6.2       40        0        0        0  observation end
~~~

runs/f2-final-always/fw-state-plus40.txt

~~~text
--- 07:29:51.401 boot_id f2d7d993-50b2-4e11-a2ee-95e724ab9484 uptime 85.32 s
qubes-firewall: activating [SubState=auto-restart Result=exit-code NRestarts=8 ]
qubes-network:  activating [SubState=auto-restart Result=exit-code NRestarts=8 ]
ip_forward: 0
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:29:47.014761 e2e-u27v-fw qubes-firewall[944]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 07:29:47.014761 e2e-u27v-fw qubes-firewall[944]:     from qubesagent.firewall import main
Dec 14 07:29:47.014761 e2e-u27v-fw qubes-firewall[944]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 07:29:47.014761 e2e-u27v-fw qubes-firewall[944]:     import qubesdb
Dec 14 07:29:47.014761 e2e-u27v-fw qubes-firewall[944]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 07:29:47.014761 e2e-u27v-fw qubes-firewall[944]:     raise ModuleNotFoundError(
Dec 14 07:29:47.014761 e2e-u27v-fw qubes-firewall[944]:         "No module named 'qubesdb' (u27v injected start failure)", name="qubesdb")
Dec 14 07:29:47.014761 e2e-u27v-fw qubes-firewall[944]: ModuleNotFoundError: No module named 'qubesdb' (u27v injected start failure)
Dec 14 07:29:47.037006 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 07:29:47.037074 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 07:29:47.039306 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 07:29:47.046740 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:29:47.119941 e2e-u27v-fw network-proxy-setup.sh[948]: qubes-firewall has failed, not enabling IP forwarding
Dec 14 07:29:47.124324 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 07:29:47.124974 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 07:29:47.126420 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-final-always-2/phases.txt

~~~text
run f2-final-always-2  (client rules: accept udp 203.0.113.10:9999, then drop; tcpdump: 256 packets in upstream.pcap)
  from (UTC)      secs  allowed  UDP .77  UDP .78  TCP SYN  phase starts with
  07:40:03.121     8.0       78        0        0        0  before: firewall qube running normally, client sending
  07:40:11.135     6.1       13        0        0        0  shutting the firewall qube down
  07:40:17.280    37.2        0        0        0        0  starting the firewall qube (injected qubes-firewall start failure: always)
  07:40:54.483    45.8        0        0        0        0  qvm-start returned rc=0
  07:41:40.280     4.0       29        0        0        0  end of the failure window
  07:41:44.327    12.9      123        0        0        0  repaired: flag removed, qubes-firewall restarted, qubes-network started
  07:41:57.210     3.1       23        0        0        0  observation end
~~~

</details>

<details><summary>Reverted: stock files again, same failure</summary>

runs/f2-reverted2-always/phases.txt

~~~text
run f2-reverted2-always  (client rules: accept udp 203.0.113.10:9999, then drop; tcpdump: 1615 packets in upstream.pcap)
  from (UTC)      secs  allowed  UDP .77  UDP .78  TCP SYN  phase starts with
  07:44:26.073     8.0       77        0        0        0  before: firewall qube running normally, client sending
  07:44:34.088     6.0       13        0        0        0  shutting the firewall qube down
  07:44:40.088    39.2        0        0        0        0  starting the firewall qube (injected qubes-firewall start failure: always)
  07:45:19.251    45.9      417      417      417       83  qvm-start returned rc=0
  07:46:05.160     4.1       37        8        8        2  end of the failure window
  07:46:09.251    13.0      126        0        0        0  repaired: flag removed, qubes-firewall restarted, qubes-network started
  07:46:22.280     3.1       22        0        0        0  observation end
~~~

runs/f2-reverted2-always/fw-state-plus40.txt

~~~text
--- 07:46:04.252 boot_id 618cca74-342c-4370-9a4e-32be239a31bb uptime 81.19 s
qubes-firewall: activating [SubState=auto-restart Result=exit-code NRestarts=8 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:45:54.517098 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 07:45:59.519559 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 8.
Dec 14 07:45:59.541572 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:45:59.683336 e2e-u27v-fw python3[918]: detected unhandled Python exception in '/usr/bin/qubes-firewall'
Dec 14 07:45:59.907225 e2e-u27v-fw qubes-firewall[918]: Traceback (most recent call last):
Dec 14 07:45:59.907225 e2e-u27v-fw qubes-firewall[918]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 07:45:59.907225 e2e-u27v-fw qubes-firewall[918]:     from qubesagent.firewall import main
Dec 14 07:45:59.907225 e2e-u27v-fw qubes-firewall[918]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 07:45:59.907225 e2e-u27v-fw qubes-firewall[918]:     import qubesdb
Dec 14 07:45:59.907225 e2e-u27v-fw qubes-firewall[918]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 07:45:59.907225 e2e-u27v-fw qubes-firewall[918]:     raise ModuleNotFoundError(
Dec 14 07:45:59.907225 e2e-u27v-fw qubes-firewall[918]:         "No module named 'qubesdb' (u27v injected start failure)", name="qubesdb")
Dec 14 07:45:59.907225 e2e-u27v-fw qubes-firewall[918]: ModuleNotFoundError: No module named 'qubesdb' (u27v injected start failure)
Dec 14 07:45:59.934414 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 07:45:59.936489 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 07:45:59.941051 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
~~~

</details>

<details><summary>Only the first start fails: stock files, then the changed files</summary>

runs/f2-stock-once/phases.txt

~~~text
run f2-stock-once  (client rules: accept udp 203.0.113.10:9999, then drop; tcpdump: 759 packets in upstream.pcap)
  from (UTC)      secs  allowed  UDP .77  UDP .78  TCP SYN  phase starts with
  06:45:21.096     8.0       78        0        0        0  before: firewall qube running normally, client sending
  06:45:29.110     7.7       12        0        0        0  shutting the firewall qube down
  06:45:36.855    45.2        0        0        0        0  starting the firewall qube (injected qubes-firewall start failure: once)
  06:46:22.025    50.1      445        4        4        1  qvm-start returned rc=0
  06:47:12.111     7.4       58        9        9        2  end of the failure window
  06:47:19.470    12.9      125        0        0        0  repaired: flag removed, qubes-firewall restarted, qubes-network started
  06:47:32.409     3.0       22        0        0        0  observation end
~~~

runs/f2-stock-once/journal-services.txt

~~~text
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Dec 14 06:46:19.246647 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:46:19.247716 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:46:19.248769 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:46:19.275599 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:46:19.673494 e2e-u27v-fw network-proxy-setup.sh[631]: Failed to read /qubes-netvm-gateway6
Dec 14 06:46:19.683843 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:46:23.799216 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:46:23.806128 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:46:24.247407 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-final-once/phases.txt

~~~text
run f2-final-once  (client rules: accept udp 203.0.113.10:9999, then drop; tcpdump: 706 packets in upstream.pcap)
  from (UTC)      secs  allowed  UDP .77  UDP .78  TCP SYN  phase starts with
  07:30:33.892     8.0       76        0        0        0  before: firewall qube running normally, client sending
  07:30:41.910    10.3       23        0        0        0  shutting the firewall qube down
  07:30:52.175    38.0        0        0        0        0  starting the firewall qube (injected qubes-firewall start failure: once)
  07:31:30.162    45.6      403        0        0        0  qvm-start returned rc=0
  07:32:15.760     4.0       36        2        2        0  end of the failure window
  07:32:19.742    16.2      149        0        0        0  repaired: flag removed, qubes-firewall restarted, qubes-network started
  07:32:35.934     2.8       21        0        0        0  observation end
~~~

runs/f2-final-once/journal-services.txt

~~~text
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Dec 14 07:31:28.325835 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 07:31:28.330341 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 07:31:28.337358 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 07:31:28.359543 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:31:28.503519 e2e-u27v-fw network-proxy-setup.sh[617]: qubes-firewall has failed, not enabling IP forwarding
Dec 14 07:31:28.504503 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 07:31:28.504569 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 07:31:28.509323 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
Dec 14 07:31:33.043230 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 07:31:33.044339 e2e-u27v-fw systemd[1]: qubes-network.service: Scheduled restart job, restart counter is at 1.
Dec 14 07:31:33.051121 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:31:33.288822 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 07:31:33.296862 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:31:33.541821 e2e-u27v-fw network-proxy-setup.sh[833]: Failed to read /qubes-netvm-gateway6
Dec 14 07:31:33.548814 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

</details>

<details><summary>Must keep working, changed files: normal boot; stop, start, restart, reload, crash, rule change; service turned off; restart of qubes-network</summary>

runs/f2-final-none/phases.txt

~~~text
run f2-final-none  (client rules: accept udp 203.0.113.10:9999, then drop; tcpdump: 719 packets in upstream.pcap)
  from (UTC)      secs  allowed  UDP .77  UDP .78  TCP SYN  phase starts with
  07:32:47.729     8.0       75        0        0        0  before: firewall qube running normally, client sending
  07:32:55.759    19.0       41        0        0        0  shutting the firewall qube down
  07:33:14.730    53.2        0        0        0        0  starting the firewall qube (injected qubes-firewall start failure: none)
  07:34:07.938    45.9      423        0        0        0  qvm-start returned rc=0
  07:34:53.845     3.8       37        2        2        0  end of the failure window
  07:34:57.637    12.9      125        0        0        0  repaired: flag removed, qubes-firewall restarted, qubes-network started
  07:35:10.502     3.0       23        0        0        0  observation end
~~~

runs/f2-final-mkw/phases.txt

~~~text
run f2-final-mkw  (client rules: accept udp 203.0.113.10:9999, then drop; tcpdump: 1111 packets in upstream.pcap)
  from (UTC)      secs  allowed  UDP .77  UDP .78  TCP SYN  phase starts with
  07:35:21.137     8.0       78        0        0        0  0 normal: both services up
  07:35:29.151     9.8       95        3        3        1  1 systemctl restart qubes-firewall
  07:35:38.940     8.6       83        0        0        0  2 systemctl reload qubes-firewall
  07:35:47.564    13.3      128        0        0        0  3 crash: kill -9 of the qubes-firewall main process
  07:36:00.874     6.0       58        0        0        0  3 after the automatic restart
  07:36:06.886     7.2       69        0       68        0  4 rule change while running: accept 198.51.100.78 added
  07:36:14.036     7.2       70        0        2        0  4 rule removed again
  07:36:21.186    10.7      100       95       95       19  5 systemctl stop qubes-firewall (stopped by hand)
  07:36:31.859    12.0      112        7        7        1  5 systemctl start qubes-firewall
  07:36:43.818     3.5       26        0        0        0  observation end
~~~

runs/f2-final-disabled/phases.txt

~~~text
run f2-final-disabled  (client rules: accept udp 203.0.113.10:9999, then drop; tcpdump: 719 packets in upstream.pcap)
  from (UTC)      secs  allowed  UDP .77  UDP .78  TCP SYN  phase starts with
  07:36:53.961     5.0       49        0        0        0  0 before: firewall qube running normally
  07:36:58.974     5.8       12        0        0        0  shutting the firewall qube down
  07:37:04.753    37.2        0        0        0        0  starting the firewall qube with the qubes-firewall service turned off
  07:37:41.977    20.2      168      168      168       34  qvm-start returned rc=0
  07:38:02.194    51.7       71       16       16        3  observation end
  07:38:53.926     3.2       25        0        0        0  service flag restored, firewall qube restarted
~~~

runs/f2-final-netrestart/phases.txt

~~~text
run f2-final-netrestart  (client rules: accept udp 203.0.113.10:9999, then drop; tcpdump: 874 packets in upstream.pcap)
  from (UTC)      secs  allowed  UDP .77  UDP .78  TCP SYN  phase starts with
  07:39:05.144     8.0       78        0        0        0  0 normal: both services up
  07:39:13.159     8.9       85       79       79       16  1 systemctl stop qubes-firewall (stopped by hand)
  07:39:22.045    11.1      103      103      103       20  2 systemctl restart qubes-network while qubes-firewall is stopped
  07:39:33.154    16.5      158        7        7        1  3 systemctl start qubes-firewall
  07:39:49.651     4.8       38        0        0        0  observation end
~~~

runs/f2-final-netrestart/restart-network.txt

~~~text
rc=0
~~~

</details>

<details><summary>The same steps with the stock files</summary>

runs/f2-stock-none/phases.txt

~~~text
run f2-stock-none  (client rules: accept udp 203.0.113.10:9999, then drop; tcpdump: 677 packets in upstream.pcap)
  from (UTC)      secs  allowed  UDP .77  UDP .78  TCP SYN  phase starts with
  06:13:54.981     8.0       78        0        0        0  before: firewall qube running normally, client sending
  06:14:02.997     6.4       12        0        0        0  shutting the firewall qube down
  06:14:09.359    38.7        0        0        0        0  starting the firewall qube (injected qubes-firewall start failure: none)
  06:14:48.023    46.3      405        0        0        0  qvm-start returned rc=0
  06:15:34.365     3.8       36        1        1        0  end of the failure window
  06:15:38.193    12.8      115        0        0        0  repaired: flag removed, qubes-firewall restarted, qubes-network started
  06:15:50.969     9.5       62        0        0        0  observation end
~~~

runs/f2-stock-mkw/phases.txt

~~~text
run f2-stock-mkw  (client rules: accept udp 203.0.113.10:9999, then drop; tcpdump: 1113 packets in upstream.pcap)
  from (UTC)      secs  allowed  UDP .77  UDP .78  TCP SYN  phase starts with
  06:49:57.425     8.0       79        0        0        0  0 normal: both services up
  06:50:05.437     9.8       93        1        1        0  1 systemctl restart qubes-firewall
  06:50:15.265     8.6       82        0        0        0  2 systemctl reload qubes-firewall
  06:50:23.851    13.4      129        0        0        0  3 crash: kill -9 of the qubes-firewall main process
  06:50:37.259     6.0       59        0        0        0  3 after the automatic restart
  06:50:43.272     7.2       69        0       67        0  4 rule change while running: accept 198.51.100.78 added
  06:50:50.424     7.2       70        0        2        0  4 rule removed again
  06:50:57.595    10.7      101       95       95       19  5 systemctl stop qubes-firewall (stopped by hand)
  06:51:08.289    11.8      115        9        9        2  5 systemctl start qubes-firewall
  06:51:20.127     3.1       24        0        0        0  observation end
~~~

runs/f2-stock-disabled/phases.txt

~~~text
run f2-stock-disabled  (client rules: accept udp 203.0.113.10:9999, then drop; tcpdump: 713 packets in upstream.pcap)
  from (UTC)      secs  allowed  UDP .77  UDP .78  TCP SYN  phase starts with
  06:51:30.007     5.0       49        0        0        0  0 before: firewall qube running normally
  06:51:35.019     5.6       12        0        0        0  shutting the firewall qube down
  06:51:40.636    40.1        0        0        0        0  starting the firewall qube with the qubes-firewall service turned off
  06:52:20.698    23.3      171      171      171       34  qvm-start returned rc=0
  06:52:43.963    50.1       58       15       15        3  observation end
  06:53:34.049     2.9       22        0        0        0  service flag restored, firewall qube restarted
~~~

runs/f2-stock-netrestart/phases.txt

~~~text
run f2-stock-netrestart  (client rules: accept udp 203.0.113.10:9999, then drop; tcpdump: 878 packets in upstream.pcap)
  from (UTC)      secs  allowed  UDP .77  UDP .78  TCP SYN  phase starts with
  06:53:53.489     8.0       78        0        0        0  0 normal: both services up
  06:54:01.501     9.8       88       84       83       17  1 systemctl stop qubes-firewall (stopped by hand)
  06:54:11.292    10.8      101      101      102       21  2 systemctl restart qubes-network while qubes-firewall is stopped
  06:54:22.072    16.8      157        6        6        1  3 systemctl start qubes-firewall
  06:54:38.832     4.4       36        0        0        0  observation end
~~~

</details>

<details><summary>Installing the files into the template clone (hashes, rpm -V)</summary>

logs/installs.txt

~~~text
start e2e-u27v-up rc=0 34s
start e2e-u27v-fw rc=0 40s
start e2e-u27v-c1 rc=0 58s
1514b646d508055094b7179e12cee5567d9ce2d844437f46352d059b8e764597  /usr/local/lib/python3.14/site-packages/sitecustomize.py
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: []
-- 2026-12-14T06:18:29Z install variant reviewed into the template clone
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /srv/u27v/f2/reviewed/qubes-network.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /srv/u27v/f2/reviewed/network-proxy-setup.sh
template start rc=0
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: []
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
template shutdown rc=0
start e2e-u27v-fw rc=0
start e2e-u27v-c1 rc=0
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
-- 2026-12-14T06:31:38Z install variant requires into the template clone
0d2a4c54e79fc0cf6cd07e4dc5c09e21323ddb3b564ad1c726336c8c45e69e49  /srv/u27v/f2/requires/qubes-network.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /srv/u27v/f2/stock/network-proxy-setup.sh
template start rc=0
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
0d2a4c54e79fc0cf6cd07e4dc5c09e21323ddb3b564ad1c726336c8c45e69e49  /usr/lib/systemd/system/qubes-network.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
template shutdown rc=0
start e2e-u27v-fw rc=0
start e2e-u27v-c1 rc=0
0d2a4c54e79fc0cf6cd07e4dc5c09e21323ddb3b564ad1c726336c8c45e69e49  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
-- 2026-12-14T06:40:19Z install variant stock into the template clone
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /srv/u27v/f2/stock/qubes-network.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /srv/u27v/f2/stock/network-proxy-setup.sh
template start rc=0
0d2a4c54e79fc0cf6cd07e4dc5c09e21323ddb3b564ad1c726336c8c45e69e49  /usr/lib/systemd/system/qubes-network.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
template shutdown rc=0
start e2e-u27v-fw rc=0
start e2e-u27v-c1 rc=0
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
-- 2026-12-14T06:54:44Z install variant reviewed into the template clone
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /srv/u27v/f2/reviewed/qubes-network.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /srv/u27v/f2/reviewed/network-proxy-setup.sh
template start rc=0
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
template shutdown rc=0
start e2e-u27v-fw rc=0
start e2e-u27v-c1 rc=0
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
-- 2026-12-14T07:00:05Z install variant stock into the template clone
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /srv/u27v/f2/stock/qubes-network.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /srv/u27v/f2/stock/network-proxy-setup.sh
template start rc=0
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
template shutdown rc=0
start e2e-u27v-fw rc=0
start e2e-u27v-c1 rc=0
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
start e2e-u27v-up rc=0 34s
start e2e-u27v-fw rc=0 36s
start e2e-u27v-c1 rc=0 36s
1514b646d508055094b7179e12cee5567d9ce2d844437f46352d059b8e764597  /usr/local/lib/python3.14/site-packages/sitecustomize.py
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
-- 2026-12-14T07:25:41Z install variant final into the template clone
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /srv/u27v/f2/final/qubes-network.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /srv/u27v/f2/final/network-proxy-setup.sh
template start rc=0
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
template shutdown rc=0
start e2e-u27v-fw rc=0
start e2e-u27v-c1 rc=0
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
-- 2026-12-14T07:42:01Z install variant stock into the template clone
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /srv/u27v/f2/stock/qubes-network.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /srv/u27v/f2/stock/network-proxy-setup.sh
template start rc=0
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
template shutdown rc=0
start e2e-u27v-fw rc=0
start e2e-u27v-c1 rc=0
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
~~~

</details>

Related to QubesOS/qubes-issues#2248

Written with AI assistance.
