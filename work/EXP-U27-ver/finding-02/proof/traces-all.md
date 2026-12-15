<details><summary>f2-final-always</summary>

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

runs/f2-final-always/fw-state-after-boot.txt

~~~text
--- 07:29:09.199 boot_id f2d7d993-50b2-4e11-a2ee-95e724ab9484 uptime 43.13 s
qubes-firewall: activating [SubState=auto-restart Result=exit-code NRestarts=0 ]
qubes-network:  activating [SubState=auto-restart Result=exit-code NRestarts=0 ]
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
Dec 14 07:29:04.730455 e2e-u27v-fw qubes-firewall[582]:     import qubesdb
Dec 14 07:29:04.730455 e2e-u27v-fw qubes-firewall[582]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 07:29:04.730455 e2e-u27v-fw qubes-firewall[582]:     raise ModuleNotFoundError(
Dec 14 07:29:04.730455 e2e-u27v-fw qubes-firewall[582]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 07:29:04.730455 e2e-u27v-fw qubes-firewall[582]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 07:29:04.779022 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 07:29:04.780628 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 07:29:04.784801 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 07:29:04.805142 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:29:04.931972 e2e-u27v-fw network-proxy-setup.sh[615]: qubes-firewall has failed, not enabling IP forwarding
Dec 14 07:29:04.933560 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 07:29:04.933766 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 07:29:04.935146 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
Dec 14 07:29:10.006358 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 07:29:10.033295 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:29:10.040159 e2e-u27v-fw systemd[1]: qubes-network.service: Scheduled restart job, restart counter is at 1.
~~~

runs/f2-final-always/fw-state-after-repair.txt

~~~text
--- 07:29:57.375 boot_id f2d7d993-50b2-4e11-a2ee-95e724ab9484 uptime 91.31 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:29:47.039306 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 07:29:47.046740 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:29:47.119941 e2e-u27v-fw network-proxy-setup.sh[948]: qubes-firewall has failed, not enabling IP forwarding
Dec 14 07:29:47.124324 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 07:29:47.124974 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 07:29:47.126420 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
Dec 14 07:29:52.076927 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 9.
Dec 14 07:29:52.082189 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:29:52.160818 e2e-u27v-fw systemd[1]: qubes-network.service: Scheduled restart job, restart counter is at 9.
Dec 14 07:29:52.185952 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 07:29:52.186313 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 07:29:52.194271 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:29:52.415030 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 07:29:52.422150 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:29:52.692439 e2e-u27v-fw network-proxy-setup.sh[1077]: Failed to read /qubes-netvm-gateway6
Dec 14 07:29:52.696289 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-final-always/fw-state-before.txt

~~~text
--- 07:28:03.002 boot_id e29d4857-432c-4856-b628-dc8504f4404f uptime 81.48 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table ip qubes-firewall;table ip6 qubes-firewall;table inet qubes-nat-accel;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:27:12.159584 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:27:12.783968 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 07:27:12.802333 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:27:12.871790 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 07:27:12.876858 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 07:27:13.085933 e2e-u27v-fw network-proxy-setup.sh[630]: Failed to read /qubes-netvm-gateway6
Dec 14 07:27:13.091501 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-final-always/fw-state-plus20.txt

~~~text
--- 07:29:30.614 boot_id f2d7d993-50b2-4e11-a2ee-95e724ab9484 uptime 64.54 s
qubes-firewall: activating [SubState=auto-restart Result=exit-code NRestarts=4 ]
qubes-network:  activating [SubState=auto-restart Result=exit-code NRestarts=4 ]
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
Dec 14 07:29:26.024256 e2e-u27v-fw qubes-firewall[838]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 07:29:26.024256 e2e-u27v-fw qubes-firewall[838]:     from qubesagent.firewall import main
Dec 14 07:29:26.024256 e2e-u27v-fw qubes-firewall[838]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 07:29:26.024256 e2e-u27v-fw qubes-firewall[838]:     import qubesdb
Dec 14 07:29:26.024256 e2e-u27v-fw qubes-firewall[838]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 07:29:26.024256 e2e-u27v-fw qubes-firewall[838]:     raise ModuleNotFoundError(
Dec 14 07:29:26.024256 e2e-u27v-fw qubes-firewall[838]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 07:29:26.024256 e2e-u27v-fw qubes-firewall[838]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 07:29:26.052853 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 07:29:26.053108 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 07:29:26.054034 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 07:29:26.058112 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:29:26.149311 e2e-u27v-fw network-proxy-setup.sh[842]: qubes-firewall has failed, not enabling IP forwarding
Dec 14 07:29:26.150240 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 07:29:26.150314 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 07:29:26.152929 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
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
Dec 14 07:29:47.014761 e2e-u27v-fw qubes-firewall[944]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 07:29:47.014761 e2e-u27v-fw qubes-firewall[944]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 07:29:47.037006 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 07:29:47.037074 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 07:29:47.039306 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 07:29:47.046740 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:29:47.119941 e2e-u27v-fw network-proxy-setup.sh[948]: qubes-firewall has failed, not enabling IP forwarding
Dec 14 07:29:47.124324 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 07:29:47.124974 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 07:29:47.126420 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
~~~

</details>

<details><summary>f2-final-always-2</summary>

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

runs/f2-final-always-2/fw-state-after-boot.txt

~~~text
--- 07:40:56.658 boot_id 968e5be7-37a7-418e-98d7-84487f7cf360 uptime 37.16 s
qubes-firewall: activating [SubState=start Result=success NRestarts=1 ]
qubes-network:  activating [SubState=auto-restart Result=exit-code NRestarts=0 ]
ip_forward: 0
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:40:57.131940 e2e-u27v-fw qubes-firewall[790]:     from qubesagent.firewall import main
Dec 14 07:40:57.131940 e2e-u27v-fw qubes-firewall[790]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 07:40:57.131940 e2e-u27v-fw qubes-firewall[790]:     import qubesdb
Dec 14 07:40:57.131940 e2e-u27v-fw qubes-firewall[790]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 07:40:57.131940 e2e-u27v-fw qubes-firewall[790]:     raise ModuleNotFoundError(
Dec 14 07:40:57.131940 e2e-u27v-fw qubes-firewall[790]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 07:40:57.131940 e2e-u27v-fw qubes-firewall[790]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 07:40:57.138418 e2e-u27v-fw systemd[1]: qubes-network.service: Scheduled restart job, restart counter is at 1.
Dec 14 07:40:57.190244 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 07:40:57.190465 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 07:40:57.191542 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 07:40:57.202529 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:40:57.307057 e2e-u27v-fw network-proxy-setup.sh[811]: qubes-firewall has failed, not enabling IP forwarding
Dec 14 07:40:57.308356 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 07:40:57.308421 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 07:40:57.309176 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-final-always-2/fw-state-after-repair.txt

~~~text
--- 07:41:43.968 boot_id 968e5be7-37a7-418e-98d7-84487f7cf360 uptime 84.47 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=1 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:41:34.970285 e2e-u27v-fw qubes-firewall[946]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 07:41:35.039510 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 07:41:35.040055 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 07:41:35.041034 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 07:41:35.057057 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:41:35.177240 e2e-u27v-fw network-proxy-setup.sh[950]: qubes-firewall has failed, not enabling IP forwarding
Dec 14 07:41:35.193565 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 07:41:35.194238 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 07:41:35.202439 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
Dec 14 07:41:39.902230 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 07:41:39.913400 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:41:40.096902 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 07:41:40.123251 e2e-u27v-fw systemd[1]: qubes-network.service: Scheduled restart job immediately on client request, restart counter is at 1.
Dec 14 07:41:40.127232 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:41:40.396364 e2e-u27v-fw network-proxy-setup.sh[1077]: Failed to read /qubes-netvm-gateway6
Dec 14 07:41:40.401591 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-final-always-2/fw-state-before.txt

~~~text
--- 07:39:59.505 boot_id 71de27dc-f23b-4d9c-838e-c5874bc7b024 uptime 108.67 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:38:43.275105 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:38:43.357700 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 07:38:43.507695 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 07:38:43.649737 e2e-u27v-fw network-proxy-setup.sh[637]: Failed to read /qubes-netvm-gateway6
Dec 14 07:38:43.657033 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 07:39:13.304714 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 07:39:13.413069 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 07:39:13.413855 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 07:39:22.304084 e2e-u27v-fw systemd[1]: Stopping qubes-network.service - Qubes network forwarding setup...
Dec 14 07:39:22.372183 e2e-u27v-fw systemd[1]: qubes-network.service: Deactivated successfully.
Dec 14 07:39:22.374747 e2e-u27v-fw systemd[1]: Stopped qubes-network.service - Qubes network forwarding setup.
Dec 14 07:39:22.379147 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:39:22.628664 e2e-u27v-fw network-proxy-setup.sh[1032]: Failed to read /qubes-netvm-gateway6
Dec 14 07:39:22.634067 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 07:39:33.247056 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:39:33.459032 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-final-always-2/fw-state-plus20.txt

~~~text
--- 07:41:18.251 boot_id 968e5be7-37a7-418e-98d7-84487f7cf360 uptime 58.74 s
qubes-firewall: activating [SubState=auto-restart Result=exit-code NRestarts=4 ]
qubes-network:  activating [SubState=auto-restart Result=exit-code NRestarts=4 ]
ip_forward: 0
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:41:13.629145 e2e-u27v-fw qubes-firewall[840]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 07:41:13.629145 e2e-u27v-fw qubes-firewall[840]:     from qubesagent.firewall import main
Dec 14 07:41:13.629145 e2e-u27v-fw qubes-firewall[840]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 07:41:13.629145 e2e-u27v-fw qubes-firewall[840]:     import qubesdb
Dec 14 07:41:13.629145 e2e-u27v-fw qubes-firewall[840]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 07:41:13.629145 e2e-u27v-fw qubes-firewall[840]:     raise ModuleNotFoundError(
Dec 14 07:41:13.629145 e2e-u27v-fw qubes-firewall[840]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 07:41:13.629145 e2e-u27v-fw qubes-firewall[840]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 07:41:13.658361 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 07:41:13.658587 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 07:41:13.659249 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 07:41:13.664295 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:41:13.791438 e2e-u27v-fw network-proxy-setup.sh[844]: qubes-firewall has failed, not enabling IP forwarding
Dec 14 07:41:13.793268 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 07:41:13.793526 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 07:41:13.794587 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-final-always-2/fw-state-plus40.txt

~~~text
--- 07:41:39.057 boot_id 968e5be7-37a7-418e-98d7-84487f7cf360 uptime 79.55 s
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
Requires=system.slice sysinit.target Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:41:34.970285 e2e-u27v-fw qubes-firewall[946]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 07:41:34.970285 e2e-u27v-fw qubes-firewall[946]:     from qubesagent.firewall import main
Dec 14 07:41:34.970285 e2e-u27v-fw qubes-firewall[946]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 07:41:34.970285 e2e-u27v-fw qubes-firewall[946]:     import qubesdb
Dec 14 07:41:34.970285 e2e-u27v-fw qubes-firewall[946]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 07:41:34.970285 e2e-u27v-fw qubes-firewall[946]:     raise ModuleNotFoundError(
Dec 14 07:41:34.970285 e2e-u27v-fw qubes-firewall[946]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 07:41:34.970285 e2e-u27v-fw qubes-firewall[946]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 07:41:35.039510 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 07:41:35.040055 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 07:41:35.041034 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 07:41:35.057057 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:41:35.177240 e2e-u27v-fw network-proxy-setup.sh[950]: qubes-firewall has failed, not enabling IP forwarding
Dec 14 07:41:35.193565 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 07:41:35.194238 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 07:41:35.202439 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
~~~

</details>

<details><summary>f2-final-disabled</summary>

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

runs/f2-final-disabled/fw-state-disabled-after-boot.txt

~~~text
--- 07:37:44.279 boot_id 9f5059fb-a42e-4fe1-a3bf-d8dfa007aacc uptime 36.60 s
qubes-firewall: inactive [SubState=dead Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: absent
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:37:39.821529 e2e-u27v-fw systemd[1]: qubes-firewall.service - Qubes firewall updater skipped, unmet condition check ConditionPathExists=/var/run/qubes-service/qubes-firewall
Dec 14 07:37:39.831520 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:37:40.582726 e2e-u27v-fw network-proxy-setup.sh[616]: Error: No such file or directory
Dec 14 07:37:40.582726 e2e-u27v-fw network-proxy-setup.sh[616]: list chain ip qubes dnat-dns
Dec 14 07:37:40.582726 e2e-u27v-fw network-proxy-setup.sh[616]:                     ^^^^^^^^
Dec 14 07:37:40.681339 e2e-u27v-fw network-proxy-setup.sh[624]: Failed to read /qubes-netvm-gateway6
Dec 14 07:37:40.690355 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-final-disabled/fw-state-disabled-plus15.txt

~~~text
--- 07:38:01.340 boot_id 9f5059fb-a42e-4fe1-a3bf-d8dfa007aacc uptime 53.66 s
qubes-firewall: inactive [SubState=dead Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: absent
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:37:39.821529 e2e-u27v-fw systemd[1]: qubes-firewall.service - Qubes firewall updater skipped, unmet condition check ConditionPathExists=/var/run/qubes-service/qubes-firewall
Dec 14 07:37:39.831520 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:37:40.582726 e2e-u27v-fw network-proxy-setup.sh[616]: Error: No such file or directory
Dec 14 07:37:40.582726 e2e-u27v-fw network-proxy-setup.sh[616]: list chain ip qubes dnat-dns
Dec 14 07:37:40.582726 e2e-u27v-fw network-proxy-setup.sh[616]:                     ^^^^^^^^
Dec 14 07:37:40.681339 e2e-u27v-fw network-proxy-setup.sh[624]: Failed to read /qubes-netvm-gateway6
Dec 14 07:37:40.690355 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-final-disabled/fw-state-restored.txt

~~~text
--- 07:38:51.800 boot_id 71de27dc-f23b-4d9c-838e-c5874bc7b024 uptime 40.98 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table ip qubes-firewall;table ip6 qubes-firewall;table inet qubes-nat-accel;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:38:42.486657 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:38:43.254917 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 07:38:43.275105 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:38:43.357700 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 07:38:43.507695 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 07:38:43.649737 e2e-u27v-fw network-proxy-setup.sh[637]: Failed to read /qubes-netvm-gateway6
Dec 14 07:38:43.657033 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

</details>

<details><summary>f2-final-mkw</summary>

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

runs/f2-final-mkw/fw-state-0-normal.txt

~~~text
--- 07:35:20.252 boot_id dd49d6ae-85d2-4dc0-b2b5-ed604fc1c1a3 uptime 119.32 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:34:05.142904 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:34:05.866858 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 07:34:05.886037 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:34:06.029129 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 07:34:06.114825 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 07:34:06.242105 e2e-u27v-fw network-proxy-setup.sh[636]: Failed to read /qubes-netvm-gateway6
Dec 14 07:34:06.249052 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 07:34:53.741880 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 07:34:53.799190 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 07:34:53.801670 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 07:34:53.807677 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:34:53.967935 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-final-mkw/fw-state-1-after-restart.txt

~~~text
--- 07:35:32.022 boot_id dd49d6ae-85d2-4dc0-b2b5-ed604fc1c1a3 uptime 131.10 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:34:05.866858 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 07:34:05.886037 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:34:06.029129 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 07:34:06.114825 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 07:34:06.242105 e2e-u27v-fw network-proxy-setup.sh[636]: Failed to read /qubes-netvm-gateway6
Dec 14 07:34:06.249052 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 07:34:53.741880 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 07:34:53.799190 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 07:34:53.801670 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 07:34:53.807677 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:34:53.967935 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 07:35:29.089811 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 07:35:29.137095 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 07:35:29.138569 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 07:35:29.174295 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:35:29.417336 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-final-mkw/fw-state-2-after-reload.txt

~~~text
--- 07:35:40.516 boot_id dd49d6ae-85d2-4dc0-b2b5-ed604fc1c1a3 uptime 139.57 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:34:06.029129 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 07:34:06.114825 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 07:34:06.242105 e2e-u27v-fw network-proxy-setup.sh[636]: Failed to read /qubes-netvm-gateway6
Dec 14 07:34:06.249052 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 07:34:53.741880 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 07:34:53.799190 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 07:34:53.801670 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 07:34:53.807677 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:34:53.967935 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 07:35:29.089811 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 07:35:29.137095 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 07:35:29.138569 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 07:35:29.174295 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:35:29.417336 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 07:35:38.866159 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 07:35:38.894069 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-final-mkw/fw-state-3a-just-after-crash.txt

~~~text
--- 07:35:50.131 boot_id dd49d6ae-85d2-4dc0-b2b5-ed604fc1c1a3 uptime 149.19 s
qubes-firewall: activating [SubState=auto-restart Result=signal NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:34:06.242105 e2e-u27v-fw network-proxy-setup.sh[636]: Failed to read /qubes-netvm-gateway6
Dec 14 07:34:06.249052 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 07:34:53.741880 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 07:34:53.799190 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 07:34:53.801670 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 07:34:53.807677 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:34:53.967935 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 07:35:29.089811 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 07:35:29.137095 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 07:35:29.138569 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 07:35:29.174295 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:35:29.417336 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 07:35:38.866159 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 07:35:38.894069 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 07:35:47.499297 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=killed, status=9/KILL
Dec 14 07:35:47.499771 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'signal'.
~~~

runs/f2-final-mkw/fw-state-3b-after-auto-restart.txt

~~~text
--- 07:35:59.935 boot_id dd49d6ae-85d2-4dc0-b2b5-ed604fc1c1a3 uptime 159.00 s
qubes-firewall: active [SubState=running Result=success NRestarts=1 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:34:53.799190 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 07:34:53.801670 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 07:34:53.807677 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:34:53.967935 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 07:35:29.089811 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 07:35:29.137095 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 07:35:29.138569 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 07:35:29.174295 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:35:29.417336 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 07:35:38.866159 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 07:35:38.894069 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 07:35:47.499297 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=killed, status=9/KILL
Dec 14 07:35:47.499771 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'signal'.
Dec 14 07:35:52.669305 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 07:35:52.675002 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:35:52.829976 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-final-mkw/fw-state-5a-stopped.txt

~~~text
--- 07:36:22.889 boot_id dd49d6ae-85d2-4dc0-b2b5-ed604fc1c1a3 uptime 181.95 s
qubes-firewall: inactive [SubState=dead Result=success NRestarts=1 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:34:53.967935 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 07:35:29.089811 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 07:35:29.137095 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 07:35:29.138569 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 07:35:29.174295 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:35:29.417336 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 07:35:38.866159 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 07:35:38.894069 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 07:35:47.499297 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=killed, status=9/KILL
Dec 14 07:35:47.499771 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'signal'.
Dec 14 07:35:52.669305 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 07:35:52.675002 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:35:52.829976 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 07:36:21.240211 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 07:36:21.328818 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 07:36:21.329680 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-final-mkw/fw-state-5b-started-again.txt

~~~text
--- 07:36:34.876 boot_id dd49d6ae-85d2-4dc0-b2b5-ed604fc1c1a3 uptime 193.94 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:35:29.137095 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 07:35:29.138569 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 07:35:29.174295 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:35:29.417336 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 07:35:38.866159 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 07:35:38.894069 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 07:35:47.499297 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=killed, status=9/KILL
Dec 14 07:35:47.499771 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'signal'.
Dec 14 07:35:52.669305 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 07:35:52.675002 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:35:52.829976 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 07:36:21.240211 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 07:36:21.328818 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 07:36:21.329680 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 07:36:32.001104 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:36:32.212804 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

</details>

<details><summary>f2-final-netrestart</summary>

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

runs/f2-final-netrestart/fw-state-0-normal.txt

~~~text
--- 07:39:04.320 boot_id 71de27dc-f23b-4d9c-838e-c5874bc7b024 uptime 53.49 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table ip qubes-firewall;table ip6 qubes-firewall;table inet qubes-nat-accel;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:38:42.486657 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:38:43.254917 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 07:38:43.275105 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:38:43.357700 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 07:38:43.507695 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 07:38:43.649737 e2e-u27v-fw network-proxy-setup.sh[637]: Failed to read /qubes-netvm-gateway6
Dec 14 07:38:43.657033 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-final-netrestart/fw-state-1-stopped.txt

~~~text
--- 07:39:15.187 boot_id 71de27dc-f23b-4d9c-838e-c5874bc7b024 uptime 64.36 s
qubes-firewall: inactive [SubState=dead Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:38:42.486657 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:38:43.254917 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 07:38:43.275105 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:38:43.357700 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 07:38:43.507695 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 07:38:43.649737 e2e-u27v-fw network-proxy-setup.sh[637]: Failed to read /qubes-netvm-gateway6
Dec 14 07:38:43.657033 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 07:39:13.304714 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 07:39:13.413069 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 07:39:13.413855 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-final-netrestart/fw-state-2-network-restarted.txt

~~~text
--- 07:39:24.378 boot_id 71de27dc-f23b-4d9c-838e-c5874bc7b024 uptime 73.54 s
qubes-firewall: inactive [SubState=dead Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:38:42.486657 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:38:43.254917 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 07:38:43.275105 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:38:43.357700 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 07:38:43.507695 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 07:38:43.649737 e2e-u27v-fw network-proxy-setup.sh[637]: Failed to read /qubes-netvm-gateway6
Dec 14 07:38:43.657033 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 07:39:13.304714 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 07:39:13.413069 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 07:39:13.413855 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 07:39:22.304084 e2e-u27v-fw systemd[1]: Stopping qubes-network.service - Qubes network forwarding setup...
Dec 14 07:39:22.372183 e2e-u27v-fw systemd[1]: qubes-network.service: Deactivated successfully.
Dec 14 07:39:22.374747 e2e-u27v-fw systemd[1]: Stopped qubes-network.service - Qubes network forwarding setup.
Dec 14 07:39:22.379147 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:39:22.628664 e2e-u27v-fw network-proxy-setup.sh[1032]: Failed to read /qubes-netvm-gateway6
Dec 14 07:39:22.634067 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-final-netrestart/fw-state-3a-firewall-started.txt

~~~text
--- 07:39:34.994 boot_id 71de27dc-f23b-4d9c-838e-c5874bc7b024 uptime 84.16 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:38:43.275105 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:38:43.357700 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 07:38:43.507695 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 07:38:43.649737 e2e-u27v-fw network-proxy-setup.sh[637]: Failed to read /qubes-netvm-gateway6
Dec 14 07:38:43.657033 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 07:39:13.304714 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 07:39:13.413069 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 07:39:13.413855 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 07:39:22.304084 e2e-u27v-fw systemd[1]: Stopping qubes-network.service - Qubes network forwarding setup...
Dec 14 07:39:22.372183 e2e-u27v-fw systemd[1]: qubes-network.service: Deactivated successfully.
Dec 14 07:39:22.374747 e2e-u27v-fw systemd[1]: Stopped qubes-network.service - Qubes network forwarding setup.
Dec 14 07:39:22.379147 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:39:22.628664 e2e-u27v-fw network-proxy-setup.sh[1032]: Failed to read /qubes-netvm-gateway6
Dec 14 07:39:22.634067 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 07:39:33.247056 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:39:33.459032 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-final-netrestart/fw-state-3b-ten-seconds-later.txt

~~~text
--- 07:39:44.875 boot_id 71de27dc-f23b-4d9c-838e-c5874bc7b024 uptime 94.05 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:38:43.275105 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:38:43.357700 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 07:38:43.507695 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 07:38:43.649737 e2e-u27v-fw network-proxy-setup.sh[637]: Failed to read /qubes-netvm-gateway6
Dec 14 07:38:43.657033 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 07:39:13.304714 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 07:39:13.413069 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 07:39:13.413855 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 07:39:22.304084 e2e-u27v-fw systemd[1]: Stopping qubes-network.service - Qubes network forwarding setup...
Dec 14 07:39:22.372183 e2e-u27v-fw systemd[1]: qubes-network.service: Deactivated successfully.
Dec 14 07:39:22.374747 e2e-u27v-fw systemd[1]: Stopped qubes-network.service - Qubes network forwarding setup.
Dec 14 07:39:22.379147 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:39:22.628664 e2e-u27v-fw network-proxy-setup.sh[1032]: Failed to read /qubes-netvm-gateway6
Dec 14 07:39:22.634067 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 07:39:33.247056 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:39:33.459032 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-final-netrestart/fw-state-restored.txt

~~~text
--- 07:39:50.364 boot_id 71de27dc-f23b-4d9c-838e-c5874bc7b024 uptime 99.54 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:38:43.275105 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:38:43.357700 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 07:38:43.507695 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 07:38:43.649737 e2e-u27v-fw network-proxy-setup.sh[637]: Failed to read /qubes-netvm-gateway6
Dec 14 07:38:43.657033 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 07:39:13.304714 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 07:39:13.413069 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 07:39:13.413855 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 07:39:22.304084 e2e-u27v-fw systemd[1]: Stopping qubes-network.service - Qubes network forwarding setup...
Dec 14 07:39:22.372183 e2e-u27v-fw systemd[1]: qubes-network.service: Deactivated successfully.
Dec 14 07:39:22.374747 e2e-u27v-fw systemd[1]: Stopped qubes-network.service - Qubes network forwarding setup.
Dec 14 07:39:22.379147 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:39:22.628664 e2e-u27v-fw network-proxy-setup.sh[1032]: Failed to read /qubes-netvm-gateway6
Dec 14 07:39:22.634067 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 07:39:33.247056 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:39:33.459032 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-final-netrestart/restart-network.txt

~~~text
rc=0
~~~

runs/f2-final-netrestart/start-firewall.txt

~~~text
rc=0
~~~

</details>

<details><summary>f2-final-none</summary>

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

runs/f2-final-none/fw-state-after-boot.txt

~~~text
--- 07:34:09.913 boot_id dd49d6ae-85d2-4dc0-b2b5-ed604fc1c1a3 uptime 48.97 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table ip qubes-firewall;table ip6 qubes-firewall;table inet qubes-nat-accel;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:34:05.142904 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:34:05.866858 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 07:34:05.886037 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:34:06.029129 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 07:34:06.114825 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 07:34:06.242105 e2e-u27v-fw network-proxy-setup.sh[636]: Failed to read /qubes-netvm-gateway6
Dec 14 07:34:06.249052 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-final-none/fw-state-after-repair.txt

~~~text
--- 07:34:57.576 boot_id dd49d6ae-85d2-4dc0-b2b5-ed604fc1c1a3 uptime 96.63 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:34:05.142904 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:34:05.866858 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 07:34:05.886037 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:34:06.029129 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 07:34:06.114825 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 07:34:06.242105 e2e-u27v-fw network-proxy-setup.sh[636]: Failed to read /qubes-netvm-gateway6
Dec 14 07:34:06.249052 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 07:34:53.741880 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 07:34:53.799190 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 07:34:53.801670 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 07:34:53.807677 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:34:53.967935 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-final-none/fw-state-before.txt

~~~text
--- 07:32:43.702 boot_id dc71ccf1-2bff-4831-8f53-78c9b24f1c6f uptime 108.35 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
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
Dec 14 07:32:15.751022 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 07:32:15.802187 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 07:32:15.802362 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 07:32:15.811781 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:32:15.973204 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-final-none/fw-state-plus20.txt

~~~text
--- 07:34:32.093 boot_id dd49d6ae-85d2-4dc0-b2b5-ed604fc1c1a3 uptime 71.17 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table ip qubes-firewall;table ip6 qubes-firewall;table inet qubes-nat-accel;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:34:05.142904 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:34:05.866858 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 07:34:05.886037 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:34:06.029129 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 07:34:06.114825 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 07:34:06.242105 e2e-u27v-fw network-proxy-setup.sh[636]: Failed to read /qubes-netvm-gateway6
Dec 14 07:34:06.249052 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-final-none/fw-state-plus40.txt

~~~text
--- 07:34:52.977 boot_id dd49d6ae-85d2-4dc0-b2b5-ed604fc1c1a3 uptime 92.04 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table ip qubes-firewall;table ip6 qubes-firewall;table inet qubes-nat-accel;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:34:05.142904 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:34:05.866858 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 07:34:05.886037 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:34:06.029129 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 07:34:06.114825 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 07:34:06.242105 e2e-u27v-fw network-proxy-setup.sh[636]: Failed to read /qubes-netvm-gateway6
Dec 14 07:34:06.249052 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

</details>

<details><summary>f2-final-once</summary>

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

runs/f2-final-once/fw-state-after-boot.txt

~~~text
--- 07:31:32.204 boot_id dc71ccf1-2bff-4831-8f53-78c9b24f1c6f uptime 36.85 s
qubes-firewall: activating [SubState=auto-restart Result=exit-code NRestarts=0 ]
qubes-network:  activating [SubState=auto-restart Result=exit-code NRestarts=0 ]
ip_forward: 0
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:31:28.278606 e2e-u27v-fw qubes-firewall[584]:     import qubesdb
Dec 14 07:31:28.278606 e2e-u27v-fw qubes-firewall[584]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 07:31:28.278606 e2e-u27v-fw qubes-firewall[584]:     raise ModuleNotFoundError(
Dec 14 07:31:28.278606 e2e-u27v-fw qubes-firewall[584]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 07:31:28.278606 e2e-u27v-fw qubes-firewall[584]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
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
~~~

runs/f2-final-once/fw-state-after-repair.txt

~~~text
--- 07:32:21.804 boot_id dc71ccf1-2bff-4831-8f53-78c9b24f1c6f uptime 86.55 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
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
Dec 14 07:32:15.751022 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 07:32:15.802187 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 07:32:15.802362 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 07:32:15.811781 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:32:15.973204 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-final-once/fw-state-before.txt

~~~text
--- 07:30:28.013 boot_id f2d7d993-50b2-4e11-a2ee-95e724ab9484 uptime 121.95 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:29:47.039306 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 07:29:47.046740 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:29:47.119941 e2e-u27v-fw network-proxy-setup.sh[948]: qubes-firewall has failed, not enabling IP forwarding
Dec 14 07:29:47.124324 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 07:29:47.124974 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 07:29:47.126420 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
Dec 14 07:29:52.076927 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 9.
Dec 14 07:29:52.082189 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:29:52.160818 e2e-u27v-fw systemd[1]: qubes-network.service: Scheduled restart job, restart counter is at 9.
Dec 14 07:29:52.185952 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 07:29:52.186313 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 07:29:52.194271 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:29:52.415030 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 07:29:52.422150 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:29:52.692439 e2e-u27v-fw network-proxy-setup.sh[1077]: Failed to read /qubes-netvm-gateway6
Dec 14 07:29:52.696289 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-final-once/fw-state-plus20.txt

~~~text
--- 07:31:53.812 boot_id dc71ccf1-2bff-4831-8f53-78c9b24f1c6f uptime 58.46 s
qubes-firewall: active [SubState=running Result=success NRestarts=1 ]
qubes-network:  active [SubState=exited Result=success NRestarts=1 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:31:28.278606 e2e-u27v-fw qubes-firewall[584]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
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

runs/f2-final-once/fw-state-plus40.txt

~~~text
--- 07:32:14.766 boot_id dc71ccf1-2bff-4831-8f53-78c9b24f1c6f uptime 79.41 s
qubes-firewall: active [SubState=running Result=success NRestarts=1 ]
qubes-network:  active [SubState=exited Result=success NRestarts=1 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
8a881c9ec71247235a5b3ac835ba5b1ec1efb664be5f5f835663f85cee898c0a  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:31:28.278606 e2e-u27v-fw qubes-firewall[584]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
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

<details><summary>f2-requires-always</summary>

runs/f2-requires-always/phases.txt

~~~text
run f2-requires-always  (client rules: accept udp 203.0.113.10:9999, then drop; tcpdump: 257 packets in upstream.pcap)
  from (UTC)      secs  allowed  UDP .77  UDP .78  TCP SYN  phase starts with
  06:34:22.655     8.0       76        0        0        0  before: firewall qube running normally, client sending
  06:34:30.671     7.4       12        0        0        0  shutting the firewall qube down
  06:34:38.100    40.3        0        0        0        0  starting the firewall qube (injected qubes-firewall start failure: always)
  06:35:18.422    46.6        0        0        0        0  qvm-start returned rc=0
  06:36:05.001     4.3       29        0        0        0  end of the failure window
  06:36:09.348    13.5      130        0        0        0  repaired: flag removed, qubes-firewall restarted, qubes-network started
  06:36:22.873     3.4       25        0        0        0  observation end
~~~

runs/f2-requires-always/fw-state-after-boot.txt

~~~text
--- 06:35:21.555 boot_id b6f24cca-9746-4f7d-92c6-fd64e13830b0 uptime 40.32 s
qubes-firewall: activating [SubState=auto-restart Result=exit-code NRestarts=1 ]
qubes-network:  inactive [SubState=dead Result=success NRestarts=0 ]
ip_forward: 0
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: present
0d2a4c54e79fc0cf6cd07e4dc5c09e21323ddb3b564ad1c726336c8c45e69e49  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice qubes-firewall.service Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:35:16.543602 e2e-u27v-fw systemd[1]: qubes-network.service: Job qubes-network.service/start failed with result 'dependency'.
Dec 14 06:35:21.109541 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:35:21.122591 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:35:21.478596 e2e-u27v-fw python3[752]: detected unhandled Python exception in '/usr/bin/qubes-firewall'
Dec 14 06:35:21.577593 e2e-u27v-fw qubes-firewall[752]: Traceback (most recent call last):
Dec 14 06:35:21.577593 e2e-u27v-fw qubes-firewall[752]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 06:35:21.577593 e2e-u27v-fw qubes-firewall[752]:     from qubesagent.firewall import main
Dec 14 06:35:21.577593 e2e-u27v-fw qubes-firewall[752]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 06:35:21.577593 e2e-u27v-fw qubes-firewall[752]:     import qubesdb
Dec 14 06:35:21.577593 e2e-u27v-fw qubes-firewall[752]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:35:21.577593 e2e-u27v-fw qubes-firewall[752]:     raise ModuleNotFoundError(
Dec 14 06:35:21.577593 e2e-u27v-fw qubes-firewall[752]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:35:21.577593 e2e-u27v-fw qubes-firewall[752]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:35:21.626774 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:35:21.627647 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:35:21.634556 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-requires-always/fw-state-after-repair.txt

~~~text
--- 06:36:09.742 boot_id b6f24cca-9746-4f7d-92c6-fd64e13830b0 uptime 88.46 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
0d2a4c54e79fc0cf6cd07e4dc5c09e21323ddb3b564ad1c726336c8c45e69e49  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice qubes-firewall.service Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:36:04.097470 e2e-u27v-fw qubes-firewall[929]:     from qubesagent.firewall import main
Dec 14 06:36:04.097470 e2e-u27v-fw qubes-firewall[929]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 06:36:04.097470 e2e-u27v-fw qubes-firewall[929]:     import qubesdb
Dec 14 06:36:04.097470 e2e-u27v-fw qubes-firewall[929]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:36:04.097470 e2e-u27v-fw qubes-firewall[929]:     raise ModuleNotFoundError(
Dec 14 06:36:04.097470 e2e-u27v-fw qubes-firewall[929]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:36:04.097470 e2e-u27v-fw qubes-firewall[929]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:36:04.138905 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:36:04.138990 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:36:04.141492 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:36:05.045942 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:36:05.052786 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:36:05.372959 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:36:05.404841 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:36:05.671336 e2e-u27v-fw network-proxy-setup.sh[1035]: Failed to read /qubes-netvm-gateway6
Dec 14 06:36:05.677817 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-requires-always/fw-state-before.txt

~~~text
--- 06:34:18.138 boot_id 6c25e5f8-7607-4a30-b65f-0bf3b9f9c60c uptime 97.05 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table ip qubes-firewall;table ip6 qubes-firewall;table inet qubes-nat-accel;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
0d2a4c54e79fc0cf6cd07e4dc5c09e21323ddb3b564ad1c726336c8c45e69e49  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice qubes-firewall.service Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:33:13.397104 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:33:14.109330 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:33:14.128256 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:33:14.174191 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:33:14.177505 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:33:14.335394 e2e-u27v-fw network-proxy-setup.sh[625]: Error: No such file or directory
Dec 14 06:33:14.337423 e2e-u27v-fw network-proxy-setup.sh[625]: list chain ip qubes dnat-dns
Dec 14 06:33:14.340641 e2e-u27v-fw network-proxy-setup.sh[625]:                     ^^^^^^^^
Dec 14 06:33:14.391903 e2e-u27v-fw network-proxy-setup.sh[631]: Failed to read /qubes-netvm-gateway6
Dec 14 06:33:14.396127 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:33:14.419448 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:33:14.433265 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-requires-always/fw-state-plus20.txt

~~~text
--- 06:35:43.114 boot_id b6f24cca-9746-4f7d-92c6-fd64e13830b0 uptime 61.84 s
qubes-firewall: activating [SubState=auto-restart Result=exit-code NRestarts=5 ]
qubes-network:  inactive [SubState=dead Result=success NRestarts=0 ]
ip_forward: 0
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: present
0d2a4c54e79fc0cf6cd07e4dc5c09e21323ddb3b564ad1c726336c8c45e69e49  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice qubes-firewall.service Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:35:37.591563 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:35:42.610667 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 5.
Dec 14 06:35:42.640480 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:35:42.833769 e2e-u27v-fw python3[832]: detected unhandled Python exception in '/usr/bin/qubes-firewall'
Dec 14 06:35:42.920937 e2e-u27v-fw qubes-firewall[832]: Traceback (most recent call last):
Dec 14 06:35:42.922330 e2e-u27v-fw qubes-firewall[832]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 06:35:42.922330 e2e-u27v-fw qubes-firewall[832]:     from qubesagent.firewall import main
Dec 14 06:35:42.922330 e2e-u27v-fw qubes-firewall[832]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 06:35:42.922330 e2e-u27v-fw qubes-firewall[832]:     import qubesdb
Dec 14 06:35:42.922330 e2e-u27v-fw qubes-firewall[832]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:35:42.922330 e2e-u27v-fw qubes-firewall[832]:     raise ModuleNotFoundError(
Dec 14 06:35:42.922330 e2e-u27v-fw qubes-firewall[832]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:35:42.922330 e2e-u27v-fw qubes-firewall[832]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:35:42.945704 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:35:42.945923 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:35:42.947491 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-requires-always/fw-state-plus40.txt

~~~text
--- 06:36:04.042 boot_id b6f24cca-9746-4f7d-92c6-fd64e13830b0 uptime 82.76 s
qubes-firewall: activating [SubState=start Result=success NRestarts=9 ]
qubes-network:  inactive [SubState=dead Result=success NRestarts=0 ]
ip_forward: 0
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: present
0d2a4c54e79fc0cf6cd07e4dc5c09e21323ddb3b564ad1c726336c8c45e69e49  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice qubes-firewall.service Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:35:58.853798 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:36:03.859323 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 9.
Dec 14 06:36:03.865474 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:36:04.045992 e2e-u27v-fw python3[929]: detected unhandled Python exception in '/usr/bin/qubes-firewall'
Dec 14 06:36:04.097470 e2e-u27v-fw qubes-firewall[929]: Traceback (most recent call last):
Dec 14 06:36:04.097470 e2e-u27v-fw qubes-firewall[929]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 06:36:04.097470 e2e-u27v-fw qubes-firewall[929]:     from qubesagent.firewall import main
Dec 14 06:36:04.097470 e2e-u27v-fw qubes-firewall[929]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 06:36:04.097470 e2e-u27v-fw qubes-firewall[929]:     import qubesdb
Dec 14 06:36:04.097470 e2e-u27v-fw qubes-firewall[929]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:36:04.097470 e2e-u27v-fw qubes-firewall[929]:     raise ModuleNotFoundError(
Dec 14 06:36:04.097470 e2e-u27v-fw qubes-firewall[929]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:36:04.097470 e2e-u27v-fw qubes-firewall[929]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:36:04.138905 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:36:04.138990 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:36:04.141492 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
~~~

</details>

<details><summary>f2-requires-mkw</summary>

runs/f2-requires-mkw/phases.txt

~~~text
run f2-requires-mkw  (client rules: accept udp 203.0.113.10:9999, then drop; tcpdump: 673 packets in upstream.pcap)
  from (UTC)      secs  allowed  UDP .77  UDP .78  TCP SYN  phase starts with
  06:38:50.523     8.0       78        0        0        0  0 normal: both services up
  06:38:58.537     9.9       90        0        0        0  1 systemctl restart qubes-firewall
  06:39:08.450    11.0       94        0        0        0  2 systemctl reload qubes-firewall
  06:39:19.450    13.6      120        0        0        0  3 crash: kill -9 of the qubes-firewall main process
  06:39:33.086     6.0       58        0        0        0  3 after the automatic restart
  06:39:39.123     7.2       69        0       67        0  4 rule change while running: accept 198.51.100.78 added
  06:39:46.320     7.2       70        0        2        0  4 rule removed again
  06:39:53.514    10.5        6        0        0        0  5 systemctl stop qubes-firewall (stopped by hand)
  06:40:04.054    11.5        0        0        0        0  5 systemctl start qubes-firewall
  06:40:15.551     3.1        0        0        0        0  observation end
~~~

runs/f2-requires-mkw/fw-state-0-normal.txt

~~~text
--- 06:38:49.171 boot_id 005b6f95-bde1-40dd-baf7-161bfde68662 uptime 114.83 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
0d2a4c54e79fc0cf6cd07e4dc5c09e21323ddb3b564ad1c726336c8c45e69e49  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=qubes-firewall.service system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:37:31.916810 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:37:31.917095 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:37:31.923654 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:37:31.935146 e2e-u27v-fw systemd[1]: Dependency failed for qubes-network.service - Qubes network forwarding setup.
Dec 14 06:37:31.935882 e2e-u27v-fw systemd[1]: qubes-network.service: Job qubes-network.service/start failed with result 'dependency'.
Dec 14 06:37:36.358992 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:37:36.430848 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:37:36.946054 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:38:21.180865 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:38:21.228399 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:38:21.229239 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:38:21.238217 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:38:21.386816 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:38:21.413066 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:38:21.642643 e2e-u27v-fw network-proxy-setup.sh[1001]: Failed to read /qubes-netvm-gateway6
Dec 14 06:38:21.646918 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-requires-mkw/fw-state-1-after-restart.txt

~~~text
--- 06:39:01.417 boot_id 005b6f95-bde1-40dd-baf7-161bfde68662 uptime 127.07 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
0d2a4c54e79fc0cf6cd07e4dc5c09e21323ddb3b564ad1c726336c8c45e69e49  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=qubes-firewall.service system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:38:21.238217 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:38:21.386816 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:38:21.413066 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:38:21.642643 e2e-u27v-fw network-proxy-setup.sh[1001]: Failed to read /qubes-netvm-gateway6
Dec 14 06:38:21.646918 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:38:58.412245 e2e-u27v-fw systemd[1]: Stopping qubes-network.service - Qubes network forwarding setup...
Dec 14 06:38:58.613198 e2e-u27v-fw systemd[1]: qubes-network.service: Deactivated successfully.
Dec 14 06:38:58.615151 e2e-u27v-fw systemd[1]: Stopped qubes-network.service - Qubes network forwarding setup.
Dec 14 06:38:58.617753 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:38:58.656380 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:38:58.657264 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:38:58.666287 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:38:58.815139 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:38:58.828251 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:38:59.037062 e2e-u27v-fw network-proxy-setup.sh[1225]: Failed to read /qubes-netvm-gateway6
Dec 14 06:38:59.041098 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-requires-mkw/fw-state-2-after-reload.txt

~~~text
--- 06:39:12.321 boot_id 005b6f95-bde1-40dd-baf7-161bfde68662 uptime 137.99 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
0d2a4c54e79fc0cf6cd07e4dc5c09e21323ddb3b564ad1c726336c8c45e69e49  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=qubes-firewall.service system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:38:21.413066 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:38:21.642643 e2e-u27v-fw network-proxy-setup.sh[1001]: Failed to read /qubes-netvm-gateway6
Dec 14 06:38:21.646918 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:38:58.412245 e2e-u27v-fw systemd[1]: Stopping qubes-network.service - Qubes network forwarding setup...
Dec 14 06:38:58.613198 e2e-u27v-fw systemd[1]: qubes-network.service: Deactivated successfully.
Dec 14 06:38:58.615151 e2e-u27v-fw systemd[1]: Stopped qubes-network.service - Qubes network forwarding setup.
Dec 14 06:38:58.617753 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:38:58.656380 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:38:58.657264 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:38:58.666287 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:38:58.815139 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:38:58.828251 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:38:59.037062 e2e-u27v-fw network-proxy-setup.sh[1225]: Failed to read /qubes-netvm-gateway6
Dec 14 06:38:59.041098 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:39:09.581967 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:39:09.637750 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-requires-mkw/fw-state-3a-just-after-crash.txt

~~~text
--- 06:39:21.883 boot_id 005b6f95-bde1-40dd-baf7-161bfde68662 uptime 147.54 s
qubes-firewall: activating [SubState=auto-restart Result=signal NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
0d2a4c54e79fc0cf6cd07e4dc5c09e21323ddb3b564ad1c726336c8c45e69e49  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=qubes-firewall.service system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:38:21.646918 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:38:58.412245 e2e-u27v-fw systemd[1]: Stopping qubes-network.service - Qubes network forwarding setup...
Dec 14 06:38:58.613198 e2e-u27v-fw systemd[1]: qubes-network.service: Deactivated successfully.
Dec 14 06:38:58.615151 e2e-u27v-fw systemd[1]: Stopped qubes-network.service - Qubes network forwarding setup.
Dec 14 06:38:58.617753 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:38:58.656380 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:38:58.657264 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:38:58.666287 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:38:58.815139 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:38:58.828251 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:38:59.037062 e2e-u27v-fw network-proxy-setup.sh[1225]: Failed to read /qubes-netvm-gateway6
Dec 14 06:38:59.041098 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:39:09.581967 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:39:09.637750 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:39:19.314109 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=killed, status=9/KILL
Dec 14 06:39:19.317193 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'signal'.
~~~

runs/f2-requires-mkw/fw-state-3b-after-auto-restart.txt

~~~text
--- 06:39:31.974 boot_id 005b6f95-bde1-40dd-baf7-161bfde68662 uptime 157.63 s
qubes-firewall: active [SubState=running Result=success NRestarts=1 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
0d2a4c54e79fc0cf6cd07e4dc5c09e21323ddb3b564ad1c726336c8c45e69e49  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=qubes-firewall.service system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:38:58.828251 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:38:59.037062 e2e-u27v-fw network-proxy-setup.sh[1225]: Failed to read /qubes-netvm-gateway6
Dec 14 06:38:59.041098 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:39:09.581967 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:39:09.637750 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:39:19.314109 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=killed, status=9/KILL
Dec 14 06:39:19.317193 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'signal'.
Dec 14 06:39:24.442738 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:39:24.449247 e2e-u27v-fw systemd[1]: Stopping qubes-network.service - Qubes network forwarding setup...
Dec 14 06:39:24.554222 e2e-u27v-fw systemd[1]: qubes-network.service: Deactivated successfully.
Dec 14 06:39:24.554838 e2e-u27v-fw systemd[1]: Stopped qubes-network.service - Qubes network forwarding setup.
Dec 14 06:39:24.563312 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:39:25.010941 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:39:25.017080 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:39:25.496123 e2e-u27v-fw network-proxy-setup.sh[1500]: Failed to read /qubes-netvm-gateway6
Dec 14 06:39:25.520983 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-requires-mkw/fw-state-5a-stopped.txt

~~~text
--- 06:39:55.043 boot_id 005b6f95-bde1-40dd-baf7-161bfde68662 uptime 180.72 s
qubes-firewall: inactive [SubState=dead Result=success NRestarts=1 ]
qubes-network:  inactive [SubState=dead Result=success NRestarts=0 ]
ip_forward: 0
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: present
0d2a4c54e79fc0cf6cd07e4dc5c09e21323ddb3b564ad1c726336c8c45e69e49  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=qubes-firewall.service system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:39:19.317193 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'signal'.
Dec 14 06:39:24.442738 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:39:24.449247 e2e-u27v-fw systemd[1]: Stopping qubes-network.service - Qubes network forwarding setup...
Dec 14 06:39:24.554222 e2e-u27v-fw systemd[1]: qubes-network.service: Deactivated successfully.
Dec 14 06:39:24.554838 e2e-u27v-fw systemd[1]: Stopped qubes-network.service - Qubes network forwarding setup.
Dec 14 06:39:24.563312 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:39:25.010941 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:39:25.017080 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:39:25.496123 e2e-u27v-fw network-proxy-setup.sh[1500]: Failed to read /qubes-netvm-gateway6
Dec 14 06:39:25.520983 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:39:53.452889 e2e-u27v-fw systemd[1]: Stopping qubes-network.service - Qubes network forwarding setup...
Dec 14 06:39:53.484845 e2e-u27v-fw systemd[1]: qubes-network.service: Deactivated successfully.
Dec 14 06:39:53.485255 e2e-u27v-fw systemd[1]: Stopped qubes-network.service - Qubes network forwarding setup.
Dec 14 06:39:53.492019 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:39:53.535370 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:39:53.535974 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-requires-mkw/fw-state-5b-started-again.txt

~~~text
--- 06:40:06.512 boot_id 005b6f95-bde1-40dd-baf7-161bfde68662 uptime 192.17 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  inactive [SubState=dead Result=success NRestarts=0 ]
ip_forward: 0
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
0d2a4c54e79fc0cf6cd07e4dc5c09e21323ddb3b564ad1c726336c8c45e69e49  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=qubes-firewall.service system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:39:24.449247 e2e-u27v-fw systemd[1]: Stopping qubes-network.service - Qubes network forwarding setup...
Dec 14 06:39:24.554222 e2e-u27v-fw systemd[1]: qubes-network.service: Deactivated successfully.
Dec 14 06:39:24.554838 e2e-u27v-fw systemd[1]: Stopped qubes-network.service - Qubes network forwarding setup.
Dec 14 06:39:24.563312 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:39:25.010941 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:39:25.017080 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:39:25.496123 e2e-u27v-fw network-proxy-setup.sh[1500]: Failed to read /qubes-netvm-gateway6
Dec 14 06:39:25.520983 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:39:53.452889 e2e-u27v-fw systemd[1]: Stopping qubes-network.service - Qubes network forwarding setup...
Dec 14 06:39:53.484845 e2e-u27v-fw systemd[1]: qubes-network.service: Deactivated successfully.
Dec 14 06:39:53.485255 e2e-u27v-fw systemd[1]: Stopped qubes-network.service - Qubes network forwarding setup.
Dec 14 06:39:53.492019 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:39:53.535370 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:39:53.535974 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:40:03.812170 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:40:03.974136 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

</details>

<details><summary>f2-requires-once</summary>

runs/f2-requires-once/phases.txt

~~~text
run f2-requires-once  (client rules: accept udp 203.0.113.10:9999, then drop; tcpdump: 254 packets in upstream.pcap)
  from (UTC)      secs  allowed  UDP .77  UDP .78  TCP SYN  phase starts with
  06:36:36.344     8.0       77        0        0        0  before: firewall qube running normally, client sending
  06:36:44.357     6.0       11        0        0        0  shutting the firewall qube down
  06:36:50.367    43.9        0        0        0        0  starting the firewall qube (injected qubes-firewall start failure: once)
  06:37:34.252    47.1        0        0        0        0  qvm-start returned rc=0
  06:38:21.384     4.0       29        0        0        0  end of the failure window
  06:38:25.387    12.9      123        0        0        0  repaired: flag removed, qubes-firewall restarted, qubes-network started
  06:38:38.309     3.2       24        0        0        0  observation end
~~~

runs/f2-requires-once/fw-state-after-boot.txt

~~~text
--- 06:37:37.927 boot_id 005b6f95-bde1-40dd-baf7-161bfde68662 uptime 43.58 s
qubes-firewall: active [SubState=running Result=success NRestarts=1 ]
qubes-network:  inactive [SubState=dead Result=success NRestarts=0 ]
ip_forward: 0
nft tables: table ip qubes;table ip6 qubes;table ip qubes-firewall;table ip6 qubes-firewall;table inet qubes-nat-accel;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
0d2a4c54e79fc0cf6cd07e4dc5c09e21323ddb3b564ad1c726336c8c45e69e49  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=qubes-firewall.service system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:37:31.880656 e2e-u27v-fw qubes-firewall[582]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 06:37:31.880656 e2e-u27v-fw qubes-firewall[582]:     from qubesagent.firewall import main
Dec 14 06:37:31.880656 e2e-u27v-fw qubes-firewall[582]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 06:37:31.880656 e2e-u27v-fw qubes-firewall[582]:     import qubesdb
Dec 14 06:37:31.880656 e2e-u27v-fw qubes-firewall[582]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:37:31.880656 e2e-u27v-fw qubes-firewall[582]:     raise ModuleNotFoundError(
Dec 14 06:37:31.880656 e2e-u27v-fw qubes-firewall[582]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:37:31.880656 e2e-u27v-fw qubes-firewall[582]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:37:31.916810 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:37:31.917095 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:37:31.923654 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:37:31.935146 e2e-u27v-fw systemd[1]: Dependency failed for qubes-network.service - Qubes network forwarding setup.
Dec 14 06:37:31.935882 e2e-u27v-fw systemd[1]: qubes-network.service: Job qubes-network.service/start failed with result 'dependency'.
Dec 14 06:37:36.358992 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:37:36.430848 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:37:36.946054 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-requires-once/fw-state-after-repair.txt

~~~text
--- 06:38:25.252 boot_id 005b6f95-bde1-40dd-baf7-161bfde68662 uptime 90.90 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
0d2a4c54e79fc0cf6cd07e4dc5c09e21323ddb3b564ad1c726336c8c45e69e49  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=qubes-firewall.service system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:37:31.916810 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:37:31.917095 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:37:31.923654 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:37:31.935146 e2e-u27v-fw systemd[1]: Dependency failed for qubes-network.service - Qubes network forwarding setup.
Dec 14 06:37:31.935882 e2e-u27v-fw systemd[1]: qubes-network.service: Job qubes-network.service/start failed with result 'dependency'.
Dec 14 06:37:36.358992 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:37:36.430848 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:37:36.946054 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:38:21.180865 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:38:21.228399 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:38:21.229239 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:38:21.238217 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:38:21.386816 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:38:21.413066 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:38:21.642643 e2e-u27v-fw network-proxy-setup.sh[1001]: Failed to read /qubes-netvm-gateway6
Dec 14 06:38:21.646918 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-requires-once/fw-state-before.txt

~~~text
--- 06:36:32.218 boot_id b6f24cca-9746-4f7d-92c6-fd64e13830b0 uptime 110.94 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
0d2a4c54e79fc0cf6cd07e4dc5c09e21323ddb3b564ad1c726336c8c45e69e49  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice qubes-firewall.service Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:36:04.097470 e2e-u27v-fw qubes-firewall[929]:     from qubesagent.firewall import main
Dec 14 06:36:04.097470 e2e-u27v-fw qubes-firewall[929]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 06:36:04.097470 e2e-u27v-fw qubes-firewall[929]:     import qubesdb
Dec 14 06:36:04.097470 e2e-u27v-fw qubes-firewall[929]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:36:04.097470 e2e-u27v-fw qubes-firewall[929]:     raise ModuleNotFoundError(
Dec 14 06:36:04.097470 e2e-u27v-fw qubes-firewall[929]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:36:04.097470 e2e-u27v-fw qubes-firewall[929]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:36:04.138905 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:36:04.138990 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:36:04.141492 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:36:05.045942 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:36:05.052786 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:36:05.372959 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:36:05.404841 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:36:05.671336 e2e-u27v-fw network-proxy-setup.sh[1035]: Failed to read /qubes-netvm-gateway6
Dec 14 06:36:05.677817 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-requires-once/fw-state-plus20.txt

~~~text
--- 06:37:59.537 boot_id 005b6f95-bde1-40dd-baf7-161bfde68662 uptime 65.19 s
qubes-firewall: active [SubState=running Result=success NRestarts=1 ]
qubes-network:  inactive [SubState=dead Result=success NRestarts=0 ]
ip_forward: 0
nft tables: table ip qubes;table ip6 qubes;table ip qubes-firewall;table ip6 qubes-firewall;table inet qubes-nat-accel;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
0d2a4c54e79fc0cf6cd07e4dc5c09e21323ddb3b564ad1c726336c8c45e69e49  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=qubes-firewall.service system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:37:31.880656 e2e-u27v-fw qubes-firewall[582]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 06:37:31.880656 e2e-u27v-fw qubes-firewall[582]:     from qubesagent.firewall import main
Dec 14 06:37:31.880656 e2e-u27v-fw qubes-firewall[582]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 06:37:31.880656 e2e-u27v-fw qubes-firewall[582]:     import qubesdb
Dec 14 06:37:31.880656 e2e-u27v-fw qubes-firewall[582]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:37:31.880656 e2e-u27v-fw qubes-firewall[582]:     raise ModuleNotFoundError(
Dec 14 06:37:31.880656 e2e-u27v-fw qubes-firewall[582]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:37:31.880656 e2e-u27v-fw qubes-firewall[582]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:37:31.916810 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:37:31.917095 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:37:31.923654 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:37:31.935146 e2e-u27v-fw systemd[1]: Dependency failed for qubes-network.service - Qubes network forwarding setup.
Dec 14 06:37:31.935882 e2e-u27v-fw systemd[1]: qubes-network.service: Job qubes-network.service/start failed with result 'dependency'.
Dec 14 06:37:36.358992 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:37:36.430848 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:37:36.946054 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-requires-once/fw-state-plus40.txt

~~~text
--- 06:38:20.395 boot_id 005b6f95-bde1-40dd-baf7-161bfde68662 uptime 86.05 s
qubes-firewall: active [SubState=running Result=success NRestarts=1 ]
qubes-network:  inactive [SubState=dead Result=success NRestarts=0 ]
ip_forward: 0
nft tables: table ip qubes;table ip6 qubes;table ip qubes-firewall;table ip6 qubes-firewall;table inet qubes-nat-accel;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
0d2a4c54e79fc0cf6cd07e4dc5c09e21323ddb3b564ad1c726336c8c45e69e49  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=qubes-firewall.service system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:37:31.880656 e2e-u27v-fw qubes-firewall[582]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 06:37:31.880656 e2e-u27v-fw qubes-firewall[582]:     from qubesagent.firewall import main
Dec 14 06:37:31.880656 e2e-u27v-fw qubes-firewall[582]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 06:37:31.880656 e2e-u27v-fw qubes-firewall[582]:     import qubesdb
Dec 14 06:37:31.880656 e2e-u27v-fw qubes-firewall[582]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:37:31.880656 e2e-u27v-fw qubes-firewall[582]:     raise ModuleNotFoundError(
Dec 14 06:37:31.880656 e2e-u27v-fw qubes-firewall[582]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:37:31.880656 e2e-u27v-fw qubes-firewall[582]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:37:31.916810 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:37:31.917095 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:37:31.923654 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:37:31.935146 e2e-u27v-fw systemd[1]: Dependency failed for qubes-network.service - Qubes network forwarding setup.
Dec 14 06:37:31.935882 e2e-u27v-fw systemd[1]: qubes-network.service: Job qubes-network.service/start failed with result 'dependency'.
Dec 14 06:37:36.358992 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:37:36.430848 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:37:36.946054 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

</details>

<details><summary>f2-reverted-always</summary>

runs/f2-reverted-always/phases.txt

~~~text
run f2-reverted-always  (client rules: accept udp 203.0.113.10:9999, then drop; tcpdump: 1646 packets in upstream.pcap)
  from (UTC)      secs  allowed  UDP .77  UDP .78  TCP SYN  phase starts with
  06:43:00.768     8.0       79        0        0        0  before: firewall qube running normally, client sending
  06:43:08.784     7.6       13        0        0        0  shutting the firewall qube down
  06:43:16.402    41.8        0        0        0        0  starting the firewall qube (injected qubes-firewall start failure: always)
  06:43:58.181    47.4      425      425      424       85  qvm-start returned rc=0
  06:44:45.594     4.1       38        8        9        2  end of the failure window
  06:44:49.658    13.4      129        0        0        0  repaired: flag removed, qubes-firewall restarted, qubes-network started
  06:45:03.035     3.6       27        0        0        0  observation end
~~~

runs/f2-reverted-always/fw-state-after-boot.txt

~~~text
--- 06:44:00.384 boot_id 53ee1d0f-04b6-4de7-959b-58580c1684ce uptime 41.05 s
qubes-firewall: activating [SubState=start Result=success NRestarts=1 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:43:56.225182 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:44:00.549391 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:44:00.557231 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:44:01.231528 e2e-u27v-fw python3[795]: detected unhandled Python exception in '/usr/bin/qubes-firewall'
Dec 14 06:44:01.445860 e2e-u27v-fw qubes-firewall[795]: Traceback (most recent call last):
Dec 14 06:44:01.445860 e2e-u27v-fw qubes-firewall[795]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 06:44:01.445860 e2e-u27v-fw qubes-firewall[795]:     from qubesagent.firewall import main
Dec 14 06:44:01.445860 e2e-u27v-fw qubes-firewall[795]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 06:44:01.445860 e2e-u27v-fw qubes-firewall[795]:     import qubesdb
Dec 14 06:44:01.445860 e2e-u27v-fw qubes-firewall[795]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:44:01.445860 e2e-u27v-fw qubes-firewall[795]:     raise ModuleNotFoundError(
Dec 14 06:44:01.445860 e2e-u27v-fw qubes-firewall[795]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:44:01.445860 e2e-u27v-fw qubes-firewall[795]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:44:01.492174 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:44:01.492442 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:44:01.513443 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-reverted-always/fw-state-after-repair.txt

~~~text
--- 06:44:49.949 boot_id 53ee1d0f-04b6-4de7-959b-58580c1684ce uptime 90.50 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:44:45.394378 e2e-u27v-fw python3[994]: detected unhandled Python exception in '/usr/bin/qubes-firewall'
Dec 14 06:44:45.466858 e2e-u27v-fw qubes-firewall[994]: Traceback (most recent call last):
Dec 14 06:44:45.467465 e2e-u27v-fw qubes-firewall[994]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 06:44:45.467465 e2e-u27v-fw qubes-firewall[994]:     from qubesagent.firewall import main
Dec 14 06:44:45.467465 e2e-u27v-fw qubes-firewall[994]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 06:44:45.467465 e2e-u27v-fw qubes-firewall[994]:     import qubesdb
Dec 14 06:44:45.467465 e2e-u27v-fw qubes-firewall[994]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:44:45.467465 e2e-u27v-fw qubes-firewall[994]:     raise ModuleNotFoundError(
Dec 14 06:44:45.467465 e2e-u27v-fw qubes-firewall[994]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:44:45.467465 e2e-u27v-fw qubes-firewall[994]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:44:45.497507 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:44:45.501219 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:44:45.504147 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:44:45.682338 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:44:45.689942 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:44:45.906299 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-reverted-always/fw-state-before.txt

~~~text
--- 06:42:55.172 boot_id 38af213a-8b6d-48a3-a77e-9be2c879405e uptime 94.33 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table ip qubes-firewall;table ip6 qubes-firewall;table inet qubes-nat-accel;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:41:54.019141 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:41:54.698025 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:41:54.720427 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:41:54.764022 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:41:54.767981 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:41:54.922059 e2e-u27v-fw network-proxy-setup.sh[625]: Error: No such file or directory
Dec 14 06:41:54.922059 e2e-u27v-fw network-proxy-setup.sh[625]: list chain ip qubes dnat-dns
Dec 14 06:41:54.922059 e2e-u27v-fw network-proxy-setup.sh[625]:                     ^^^^^^^^
Dec 14 06:41:54.991087 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:41:54.993484 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:41:55.027047 e2e-u27v-fw network-proxy-setup.sh[632]: Failed to read /qubes-netvm-gateway6
Dec 14 06:41:55.029978 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-reverted-always/fw-state-plus20.txt

~~~text
--- 06:44:22.961 boot_id 53ee1d0f-04b6-4de7-959b-58580c1684ce uptime 63.51 s
qubes-firewall: activating [SubState=auto-restart Result=exit-code NRestarts=4 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:44:17.753069 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:44:18.009343 e2e-u27v-fw python3[831]: detected unhandled Python exception in '/usr/bin/qubes-firewall'
Dec 14 06:44:18.085919 e2e-u27v-fw qubes-firewall[831]: Traceback (most recent call last):
Dec 14 06:44:18.085919 e2e-u27v-fw qubes-firewall[831]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 06:44:18.085919 e2e-u27v-fw qubes-firewall[831]:     from qubesagent.firewall import main
Dec 14 06:44:18.085919 e2e-u27v-fw qubes-firewall[831]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 06:44:18.085919 e2e-u27v-fw qubes-firewall[831]:     import qubesdb
Dec 14 06:44:18.085919 e2e-u27v-fw qubes-firewall[831]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:44:18.085919 e2e-u27v-fw qubes-firewall[831]:     raise ModuleNotFoundError(
Dec 14 06:44:18.085919 e2e-u27v-fw qubes-firewall[831]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:44:18.085919 e2e-u27v-fw qubes-firewall[831]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:44:18.129116 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:44:18.129337 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:44:18.130481 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:44:23.208509 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 5.
Dec 14 06:44:23.213045 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
~~~

runs/f2-reverted-always/fw-state-plus40.txt

~~~text
--- 06:44:44.166 boot_id 53ee1d0f-04b6-4de7-959b-58580c1684ce uptime 84.71 s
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
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:44:34.491543 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:44:39.705293 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 8.
Dec 14 06:44:39.721949 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:44:39.856365 e2e-u27v-fw python3[918]: detected unhandled Python exception in '/usr/bin/qubes-firewall'
Dec 14 06:44:39.936863 e2e-u27v-fw qubes-firewall[918]: Traceback (most recent call last):
Dec 14 06:44:39.936863 e2e-u27v-fw qubes-firewall[918]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 06:44:39.936863 e2e-u27v-fw qubes-firewall[918]:     from qubesagent.firewall import main
Dec 14 06:44:39.936863 e2e-u27v-fw qubes-firewall[918]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 06:44:39.936863 e2e-u27v-fw qubes-firewall[918]:     import qubesdb
Dec 14 06:44:39.936863 e2e-u27v-fw qubes-firewall[918]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:44:39.936863 e2e-u27v-fw qubes-firewall[918]:     raise ModuleNotFoundError(
Dec 14 06:44:39.936863 e2e-u27v-fw qubes-firewall[918]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:44:39.936863 e2e-u27v-fw qubes-firewall[918]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:44:39.963160 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:44:39.963236 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:44:39.963976 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
~~~

</details>

<details><summary>f2-reverted2-always</summary>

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

runs/f2-reverted2-always/fw-state-after-boot.txt

~~~text
--- 07:45:21.555 boot_id 618cca74-342c-4370-9a4e-32be239a31bb uptime 38.50 s
qubes-firewall: activating [SubState=start Result=success NRestarts=1 ]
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
Dec 14 07:45:17.272277 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 07:45:21.530483 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 07:45:21.536431 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:45:21.694263 e2e-u27v-fw python3[792]: detected unhandled Python exception in '/usr/bin/qubes-firewall'
Dec 14 07:45:21.752186 e2e-u27v-fw qubes-firewall[792]: Traceback (most recent call last):
Dec 14 07:45:21.752186 e2e-u27v-fw qubes-firewall[792]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 07:45:21.752186 e2e-u27v-fw qubes-firewall[792]:     from qubesagent.firewall import main
Dec 14 07:45:21.752186 e2e-u27v-fw qubes-firewall[792]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 07:45:21.752186 e2e-u27v-fw qubes-firewall[792]:     import qubesdb
Dec 14 07:45:21.752186 e2e-u27v-fw qubes-firewall[792]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 07:45:21.752186 e2e-u27v-fw qubes-firewall[792]:     raise ModuleNotFoundError(
Dec 14 07:45:21.752186 e2e-u27v-fw qubes-firewall[792]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 07:45:21.752186 e2e-u27v-fw qubes-firewall[792]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 07:45:21.803139 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 07:45:21.803362 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 07:45:21.806354 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-reverted2-always/fw-state-after-repair.txt

~~~text
--- 07:46:09.275 boot_id 618cca74-342c-4370-9a4e-32be239a31bb uptime 86.23 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:45:59.907225 e2e-u27v-fw qubes-firewall[918]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 07:45:59.907225 e2e-u27v-fw qubes-firewall[918]:     import qubesdb
Dec 14 07:45:59.907225 e2e-u27v-fw qubes-firewall[918]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 07:45:59.907225 e2e-u27v-fw qubes-firewall[918]:     raise ModuleNotFoundError(
Dec 14 07:45:59.907225 e2e-u27v-fw qubes-firewall[918]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 07:45:59.907225 e2e-u27v-fw qubes-firewall[918]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 07:45:59.934414 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 07:45:59.936489 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 07:45:59.941051 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 07:46:05.018248 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 9.
Dec 14 07:46:05.023439 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:46:05.365375 e2e-u27v-fw python3[1010]: detected unhandled Python exception in '/usr/bin/qubes-firewall'
Dec 14 07:46:05.395402 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 07:46:05.399006 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 07:46:05.426210 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:46:05.601005 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-reverted2-always/fw-state-before.txt

~~~text
--- 07:44:21.020 boot_id 82cd88ba-4688-47bf-9c51-76ab98541cd1 uptime 81.80 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table ip qubes-firewall;table ip6 qubes-firewall;table inet qubes-nat-accel;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 07:43:29.341852 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:43:29.956952 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 07:43:29.974843 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 07:43:30.031200 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 07:43:30.031757 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 07:43:30.212586 e2e-u27v-fw network-proxy-setup.sh[628]: Failed to read /qubes-netvm-gateway6
Dec 14 07:43:30.216072 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-reverted2-always/fw-state-plus20.txt

~~~text
--- 07:45:43.234 boot_id 618cca74-342c-4370-9a4e-32be239a31bb uptime 60.17 s
qubes-firewall: activating [SubState=auto-restart Result=exit-code NRestarts=4 ]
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
Dec 14 07:45:38.200388 e2e-u27v-fw python3[832]: detected unhandled Python exception in '/usr/bin/qubes-firewall'
Dec 14 07:45:38.319608 e2e-u27v-fw qubes-firewall[832]: Traceback (most recent call last):
Dec 14 07:45:38.319608 e2e-u27v-fw qubes-firewall[832]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 07:45:38.319608 e2e-u27v-fw qubes-firewall[832]:     from qubesagent.firewall import main
Dec 14 07:45:38.319608 e2e-u27v-fw qubes-firewall[832]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 07:45:38.319608 e2e-u27v-fw qubes-firewall[832]:     import qubesdb
Dec 14 07:45:38.319608 e2e-u27v-fw qubes-firewall[832]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 07:45:38.319608 e2e-u27v-fw qubes-firewall[832]:     raise ModuleNotFoundError(
Dec 14 07:45:38.319608 e2e-u27v-fw qubes-firewall[832]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 07:45:38.319608 e2e-u27v-fw qubes-firewall[832]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 07:45:38.345310 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 07:45:38.345548 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 07:45:38.387255 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 07:45:43.346491 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 5.
Dec 14 07:45:43.353048 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 07:45:43.542415 e2e-u27v-fw python3[888]: detected unhandled Python exception in '/usr/bin/qubes-firewall'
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
Dec 14 07:45:59.907225 e2e-u27v-fw qubes-firewall[918]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 07:45:59.907225 e2e-u27v-fw qubes-firewall[918]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 07:45:59.934414 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 07:45:59.936489 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 07:45:59.941051 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
~~~

</details>

<details><summary>f2-reviewed-always</summary>

runs/f2-reviewed-always/phases.txt

~~~text
run f2-reviewed-always  (client rules: accept udp 203.0.113.10:9999, then drop; tcpdump: 253 packets in upstream.pcap)
  from (UTC)      secs  allowed  UDP .77  UDP .78  TCP SYN  phase starts with
  06:20:51.984     8.0       78        0        0        0  before: firewall qube running normally, client sending
  06:20:59.996     6.4       12        0        0        0  shutting the firewall qube down
  06:21:06.425    40.3        0        0        0        0  starting the firewall qube (injected qubes-firewall start failure: always)
  06:21:46.717    45.2        0        0        0        0  qvm-start returned rc=0
  06:22:31.900     4.1       30        0        0        0  end of the failure window
  06:22:35.965    12.8      120        0        0        0  repaired: flag removed, qubes-firewall restarted, qubes-network started
  06:22:48.758     4.4       32        0        0        0  observation end
~~~

runs/f2-reviewed-always/fw-state-after-boot.txt

~~~text
--- 06:21:48.525 boot_id ef797d87-4d68-420d-9761-67bf95540458 uptime 39.09 s
qubes-firewall: activating [SubState=auto-restart Result=exit-code NRestarts=0 ]
qubes-network:  activating [SubState=auto-restart Result=exit-code NRestarts=0 ]
ip_forward: 0
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:21:44.814154 e2e-u27v-fw qubes-firewall[583]:     import qubesdb
Dec 14 06:21:44.814154 e2e-u27v-fw qubes-firewall[583]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:21:44.814154 e2e-u27v-fw qubes-firewall[583]:     raise ModuleNotFoundError(
Dec 14 06:21:44.814154 e2e-u27v-fw qubes-firewall[583]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:21:44.814154 e2e-u27v-fw qubes-firewall[583]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:21:44.878964 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:21:44.881203 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:21:44.887054 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:21:44.904139 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:21:45.048490 e2e-u27v-fw network-proxy-setup.sh[616]: qubes-firewall is enabled but not running, not enabling IP forwarding
Dec 14 06:21:45.051149 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:21:45.051227 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 06:21:45.052217 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
Dec 14 06:21:49.454926 e2e-u27v-fw systemd[1]: qubes-network.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:21:49.456854 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:21:49.460569 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
~~~

runs/f2-reviewed-always/fw-state-after-repair.txt

~~~text
--- 06:22:35.728 boot_id ef797d87-4d68-420d-9761-67bf95540458 uptime 86.29 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=1 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:22:26.623741 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:22:26.629564 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:22:26.697580 e2e-u27v-fw network-proxy-setup.sh[951]: qubes-firewall is enabled but not running, not enabling IP forwarding
Dec 14 06:22:26.697693 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:22:26.697909 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 06:22:26.698282 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
Dec 14 06:22:31.646836 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 9.
Dec 14 06:22:31.653802 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:22:31.682899 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:22:31.684156 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:22:31.692049 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:22:31.716560 e2e-u27v-fw systemd[1]: qubes-network.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:22:31.866668 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:22:31.873025 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:22:32.182216 e2e-u27v-fw network-proxy-setup.sh[1080]: Failed to read /qubes-netvm-gateway6
Dec 14 06:22:32.188184 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-reviewed-always/fw-state-before.txt

~~~text
--- 06:20:47.174 boot_id b0701fdf-1847-40d4-9729-a743bef55d9c uptime 79.31 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table ip qubes-firewall;table ip6 qubes-firewall;table inet qubes-nat-accel;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:19:58.224060 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:19:58.859944 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:19:58.880567 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:19:58.941002 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:19:58.943118 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:19:59.166805 e2e-u27v-fw network-proxy-setup.sh[631]: Failed to read /qubes-netvm-gateway6
Dec 14 06:19:59.168083 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-reviewed-always/fw-state-plus20.txt

~~~text
--- 06:22:10.090 boot_id ef797d87-4d68-420d-9761-67bf95540458 uptime 60.65 s
qubes-firewall: activating [SubState=auto-restart Result=exit-code NRestarts=4 ]
qubes-network:  activating [SubState=auto-restart Result=exit-code NRestarts=4 ]
ip_forward: 0
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:22:05.608060 e2e-u27v-fw qubes-firewall[840]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 06:22:05.608060 e2e-u27v-fw qubes-firewall[840]:     from qubesagent.firewall import main
Dec 14 06:22:05.608060 e2e-u27v-fw qubes-firewall[840]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 06:22:05.608060 e2e-u27v-fw qubes-firewall[840]:     import qubesdb
Dec 14 06:22:05.608060 e2e-u27v-fw qubes-firewall[840]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:22:05.608060 e2e-u27v-fw qubes-firewall[840]:     raise ModuleNotFoundError(
Dec 14 06:22:05.608060 e2e-u27v-fw qubes-firewall[840]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:22:05.608060 e2e-u27v-fw qubes-firewall[840]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:22:05.632921 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:22:05.632991 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:22:05.633553 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:22:05.644993 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:22:05.693118 e2e-u27v-fw network-proxy-setup.sh[844]: qubes-firewall is enabled but not running, not enabling IP forwarding
Dec 14 06:22:05.696244 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:22:05.696830 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 06:22:05.698003 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-reviewed-always/fw-state-plus40.txt

~~~text
--- 06:22:30.883 boot_id ef797d87-4d68-420d-9761-67bf95540458 uptime 81.45 s
qubes-firewall: activating [SubState=auto-restart Result=exit-code NRestarts=8 ]
qubes-network:  activating [SubState=auto-restart Result=exit-code NRestarts=8 ]
ip_forward: 0
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:22:26.594905 e2e-u27v-fw qubes-firewall[947]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 06:22:26.594905 e2e-u27v-fw qubes-firewall[947]:     from qubesagent.firewall import main
Dec 14 06:22:26.594905 e2e-u27v-fw qubes-firewall[947]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 06:22:26.594905 e2e-u27v-fw qubes-firewall[947]:     import qubesdb
Dec 14 06:22:26.594905 e2e-u27v-fw qubes-firewall[947]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:22:26.594905 e2e-u27v-fw qubes-firewall[947]:     raise ModuleNotFoundError(
Dec 14 06:22:26.594905 e2e-u27v-fw qubes-firewall[947]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:22:26.594905 e2e-u27v-fw qubes-firewall[947]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:22:26.622197 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:22:26.622658 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:22:26.623741 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:22:26.629564 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:22:26.697580 e2e-u27v-fw network-proxy-setup.sh[951]: qubes-firewall is enabled but not running, not enabling IP forwarding
Dec 14 06:22:26.697693 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:22:26.697909 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 06:22:26.698282 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
~~~

</details>

<details><summary>f2-reviewed-always-2</summary>

runs/f2-reviewed-always-2/phases.txt

~~~text
run f2-reviewed-always-2  (client rules: accept udp 203.0.113.10:9999, then drop; tcpdump: 263 packets in upstream.pcap)
  from (UTC)      secs  allowed  UDP .77  UDP .78  TCP SYN  phase starts with
  06:58:04.875     8.0       79        0        0        0  before: firewall qube running normally, client sending
  06:58:12.889     6.0       13        0        0        0  shutting the firewall qube down
  06:58:18.938    38.8        0        0        0        0  starting the firewall qube (injected qubes-firewall start failure: always)
  06:58:57.762    46.0        0        0        0        0  qvm-start returned rc=0
  06:59:43.774     4.0       30        0        0        0  end of the failure window
  06:59:47.772    13.1      125        0        0        0  repaired: flag removed, qubes-firewall restarted, qubes-network started
  07:00:00.851     3.3       24        0        0        0  observation end
~~~

runs/f2-reviewed-always-2/fw-state-after-boot.txt

~~~text
--- 06:59:00.339 boot_id 07bbb971-a208-49e4-8906-1ed10b5d80ae uptime 38.47 s
qubes-firewall: activating [SubState=start Result=success NRestarts=1 ]
qubes-network:  activating [SubState=auto-restart-queued Result=exit-code NRestarts=1 ]
ip_forward: 0
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:59:00.713432 e2e-u27v-fw qubes-firewall[788]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 06:59:00.713432 e2e-u27v-fw qubes-firewall[788]:     from qubesagent.firewall import main
Dec 14 06:59:00.713432 e2e-u27v-fw qubes-firewall[788]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 06:59:00.713432 e2e-u27v-fw qubes-firewall[788]:     import qubesdb
Dec 14 06:59:00.713432 e2e-u27v-fw qubes-firewall[788]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:59:00.713432 e2e-u27v-fw qubes-firewall[788]:     raise ModuleNotFoundError(
Dec 14 06:59:00.713432 e2e-u27v-fw qubes-firewall[788]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:59:00.713432 e2e-u27v-fw qubes-firewall[788]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:59:00.733001 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:59:00.733226 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:59:00.733464 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:59:00.751074 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:59:00.892086 e2e-u27v-fw network-proxy-setup.sh[810]: qubes-firewall is enabled but not running, not enabling IP forwarding
Dec 14 06:59:00.894157 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:59:00.894244 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 06:59:00.895326 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-reviewed-always-2/fw-state-after-repair.txt

~~~text
--- 06:59:47.836 boot_id 07bbb971-a208-49e4-8906-1ed10b5d80ae uptime 85.97 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=1 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:59:42.767208 e2e-u27v-fw qubes-firewall[966]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:59:42.797979 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:59:42.799444 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:59:42.801402 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:59:42.809181 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:59:42.873856 e2e-u27v-fw network-proxy-setup.sh[977]: qubes-firewall is enabled but not running, not enabling IP forwarding
Dec 14 06:59:42.873350 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:59:42.873421 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 06:59:42.874425 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
Dec 14 06:59:43.758341 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:59:43.765303 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:59:43.905046 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:59:43.931048 e2e-u27v-fw systemd[1]: qubes-network.service: Scheduled restart job immediately on client request, restart counter is at 1.
Dec 14 06:59:43.940406 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:59:44.218987 e2e-u27v-fw network-proxy-setup.sh[1085]: Failed to read /qubes-netvm-gateway6
Dec 14 06:59:44.226365 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-reviewed-always-2/fw-state-before.txt

~~~text
--- 06:58:01.483 boot_id 7bf94633-3878-4199-9646-4984873d1a7e uptime 137.36 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:57:24.777970 e2e-u27v-fw network-proxy-setup.sh[1027]: qubes-firewall is enabled but not running, not enabling IP forwarding
Dec 14 06:57:24.779736 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:57:24.779976 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 06:57:24.780156 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
Dec 14 06:57:29.991305 e2e-u27v-fw systemd[1]: qubes-network.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:57:29.995051 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:57:30.055085 e2e-u27v-fw network-proxy-setup.sh[1095]: qubes-firewall is enabled but not running, not enabling IP forwarding
Dec 14 06:57:30.056291 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:57:30.056355 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 06:57:30.059091 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
Dec 14 06:57:35.069825 e2e-u27v-fw systemd[1]: qubes-network.service: Scheduled restart job, restart counter is at 2.
Dec 14 06:57:35.077271 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:57:35.268007 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:57:35.279699 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:57:35.590136 e2e-u27v-fw network-proxy-setup.sh[1154]: Failed to read /qubes-netvm-gateway6
Dec 14 06:57:35.592895 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-reviewed-always-2/fw-state-plus20.txt

~~~text
--- 06:59:22.009 boot_id 07bbb971-a208-49e4-8906-1ed10b5d80ae uptime 60.14 s
qubes-firewall: activating [SubState=auto-restart Result=exit-code NRestarts=5 ]
qubes-network:  activating [SubState=auto-restart Result=exit-code NRestarts=5 ]
ip_forward: 0
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:59:21.767868 e2e-u27v-fw qubes-firewall[859]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 06:59:21.767868 e2e-u27v-fw qubes-firewall[859]:     from qubesagent.firewall import main
Dec 14 06:59:21.767868 e2e-u27v-fw qubes-firewall[859]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 06:59:21.767868 e2e-u27v-fw qubes-firewall[859]:     import qubesdb
Dec 14 06:59:21.767868 e2e-u27v-fw qubes-firewall[859]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:59:21.767868 e2e-u27v-fw qubes-firewall[859]:     raise ModuleNotFoundError(
Dec 14 06:59:21.767868 e2e-u27v-fw qubes-firewall[859]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:59:21.767868 e2e-u27v-fw qubes-firewall[859]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:59:21.809386 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:59:21.810172 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:59:21.819923 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:59:21.825285 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:59:21.893081 e2e-u27v-fw network-proxy-setup.sh[866]: qubes-firewall is enabled but not running, not enabling IP forwarding
Dec 14 06:59:21.893098 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:59:21.893160 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 06:59:21.894817 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-reviewed-always-2/fw-state-plus40.txt

~~~text
--- 06:59:42.982 boot_id 07bbb971-a208-49e4-8906-1ed10b5d80ae uptime 81.12 s
qubes-firewall: activating [SubState=auto-restart Result=exit-code NRestarts=9 ]
qubes-network:  activating [SubState=auto-restart Result=exit-code NRestarts=9 ]
ip_forward: 0
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:59:42.767208 e2e-u27v-fw qubes-firewall[966]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 06:59:42.767208 e2e-u27v-fw qubes-firewall[966]:     from qubesagent.firewall import main
Dec 14 06:59:42.767208 e2e-u27v-fw qubes-firewall[966]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 06:59:42.767208 e2e-u27v-fw qubes-firewall[966]:     import qubesdb
Dec 14 06:59:42.767208 e2e-u27v-fw qubes-firewall[966]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:59:42.767208 e2e-u27v-fw qubes-firewall[966]:     raise ModuleNotFoundError(
Dec 14 06:59:42.767208 e2e-u27v-fw qubes-firewall[966]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:59:42.767208 e2e-u27v-fw qubes-firewall[966]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:59:42.797979 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:59:42.799444 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:59:42.801402 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:59:42.809181 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:59:42.873856 e2e-u27v-fw network-proxy-setup.sh[977]: qubes-firewall is enabled but not running, not enabling IP forwarding
Dec 14 06:59:42.873350 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:59:42.873421 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 06:59:42.874425 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
~~~

</details>

<details><summary>f2-reviewed-disabled</summary>

runs/f2-reviewed-disabled/phases.txt

~~~text
run f2-reviewed-disabled  (client rules: accept udp 203.0.113.10:9999, then drop; tcpdump: 803 packets in upstream.pcap)
  from (UTC)      secs  allowed  UDP .77  UDP .78  TCP SYN  phase starts with
  06:29:17.577     5.0       49        0        0        0  0 before: firewall qube running normally
  06:29:22.590     7.0       14        0        0        0  shutting the firewall qube down
  06:29:29.613    40.0        0        0        0        0  starting the firewall qube with the qubes-firewall service turned off
  06:30:09.584    23.3      190      190      190       38  qvm-start returned rc=0
  06:30:32.872    60.7       60       26       26        6  observation end
  06:31:33.605     3.5       27        0        0        0  service flag restored, firewall qube restarted
~~~

runs/f2-reviewed-disabled/fw-state-disabled-after-boot.txt

~~~text
--- 06:30:12.247 boot_id 813044e0-5e98-4004-b85a-ad99e29e1dac uptime 39.32 s
qubes-firewall: inactive [SubState=dead Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: absent
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:30:07.395703 e2e-u27v-fw systemd[1]: qubes-firewall.service - Qubes firewall updater skipped, unmet condition check ConditionPathExists=/var/run/qubes-service/qubes-firewall
Dec 14 06:30:07.423024 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:30:08.276750 e2e-u27v-fw network-proxy-setup.sh[618]: Error: No such file or directory
Dec 14 06:30:08.276750 e2e-u27v-fw network-proxy-setup.sh[618]: list chain ip qubes dnat-dns
Dec 14 06:30:08.276750 e2e-u27v-fw network-proxy-setup.sh[618]:                     ^^^^^^^^
Dec 14 06:30:08.386847 e2e-u27v-fw network-proxy-setup.sh[627]: Failed to read /qubes-netvm-gateway6
Dec 14 06:30:08.397636 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-reviewed-disabled/fw-state-disabled-plus15.txt

~~~text
--- 06:30:32.100 boot_id 813044e0-5e98-4004-b85a-ad99e29e1dac uptime 59.17 s
qubes-firewall: inactive [SubState=dead Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: absent
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:30:07.395703 e2e-u27v-fw systemd[1]: qubes-firewall.service - Qubes firewall updater skipped, unmet condition check ConditionPathExists=/var/run/qubes-service/qubes-firewall
Dec 14 06:30:07.423024 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:30:08.276750 e2e-u27v-fw network-proxy-setup.sh[618]: Error: No such file or directory
Dec 14 06:30:08.276750 e2e-u27v-fw network-proxy-setup.sh[618]: list chain ip qubes dnat-dns
Dec 14 06:30:08.276750 e2e-u27v-fw network-proxy-setup.sh[618]:                     ^^^^^^^^
Dec 14 06:30:08.386847 e2e-u27v-fw network-proxy-setup.sh[627]: Failed to read /qubes-netvm-gateway6
Dec 14 06:30:08.397636 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-reviewed-disabled/fw-state-restored.txt

~~~text
--- 06:31:31.691 boot_id 56c9a33d-608d-4f12-9bf7-f085d211ce70 uptime 45.28 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table ip qubes-firewall;table ip6 qubes-firewall;table inet qubes-nat-accel;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:31:23.824169 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:31:24.776244 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:31:24.798768 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:31:24.896645 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:31:25.041826 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:31:25.163234 e2e-u27v-fw network-proxy-setup.sh[638]: Failed to read /qubes-netvm-gateway6
Dec 14 06:31:25.169911 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

</details>

<details><summary>f2-reviewed-mkw</summary>

runs/f2-reviewed-mkw/phases.txt

~~~text
run f2-reviewed-mkw  (client rules: accept udp 203.0.113.10:9999, then drop; tcpdump: 1170 packets in upstream.pcap)
  from (UTC)      secs  allowed  UDP .77  UDP .78  TCP SYN  phase starts with
  06:27:36.826     8.0       78        0        0        0  0 normal: both services up
  06:27:44.858    10.0       93        2        2        0  1 systemctl restart qubes-firewall
  06:27:54.811     9.3       86        0        0        0  2 systemctl reload qubes-firewall
  06:28:04.128    13.6      131        0        0        0  3 crash: kill -9 of the qubes-firewall main process
  06:28:17.741     6.0       59        0        0        0  3 after the automatic restart
  06:28:23.763     7.2       70        0       68        0  4 rule change while running: accept 198.51.100.78 added
  06:28:30.930     7.2       69        0        2        0  4 rule removed again
  06:28:38.083    12.7      108      102      102       20  5 systemctl stop qubes-firewall (stopped by hand)
  06:28:50.828    13.9      125       13       13        3  5 systemctl start qubes-firewall
  06:29:04.696     4.1       30        0        0        0  observation end
~~~

runs/f2-reviewed-mkw/fw-state-0-normal.txt

~~~text
--- 06:27:35.187 boot_id e322b460-78c1-40b3-8583-260fd3886c95 uptime 112.69 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:26:18.305941 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:26:19.068977 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:26:19.078683 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:26:19.134717 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:26:19.319614 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:26:19.424424 e2e-u27v-fw network-proxy-setup.sh[635]: Failed to read /qubes-netvm-gateway6
Dec 14 06:26:19.427845 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:27:07.866218 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:27:07.918949 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:27:07.921289 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:27:07.929095 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:27:08.099578 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-reviewed-mkw/fw-state-1-after-restart.txt

~~~text
--- 06:27:47.091 boot_id e322b460-78c1-40b3-8583-260fd3886c95 uptime 124.60 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:26:19.068977 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:26:19.078683 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:26:19.134717 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:26:19.319614 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:26:19.424424 e2e-u27v-fw network-proxy-setup.sh[635]: Failed to read /qubes-netvm-gateway6
Dec 14 06:26:19.427845 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:27:07.866218 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:27:07.918949 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:27:07.921289 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:27:07.929095 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:27:08.099578 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:27:44.121578 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:27:44.158300 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:27:44.158571 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:27:44.164387 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:27:44.347546 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-reviewed-mkw/fw-state-2-after-reload.txt

~~~text
--- 06:27:56.119 boot_id e322b460-78c1-40b3-8583-260fd3886c95 uptime 133.62 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:26:19.134717 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:26:19.319614 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:26:19.424424 e2e-u27v-fw network-proxy-setup.sh[635]: Failed to read /qubes-netvm-gateway6
Dec 14 06:26:19.427845 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:27:07.866218 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:27:07.918949 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:27:07.921289 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:27:07.929095 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:27:08.099578 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:27:44.121578 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:27:44.158300 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:27:44.158571 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:27:44.164387 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:27:44.347546 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:27:54.254943 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:27:54.287474 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-reviewed-mkw/fw-state-3a-just-after-crash.txt

~~~text
--- 06:28:05.962 boot_id e322b460-78c1-40b3-8583-260fd3886c95 uptime 143.46 s
qubes-firewall: activating [SubState=auto-restart Result=signal NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:26:19.424424 e2e-u27v-fw network-proxy-setup.sh[635]: Failed to read /qubes-netvm-gateway6
Dec 14 06:26:19.427845 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:27:07.866218 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:27:07.918949 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:27:07.921289 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:27:07.929095 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:27:08.099578 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:27:44.121578 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:27:44.158300 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:27:44.158571 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:27:44.164387 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:27:44.347546 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:27:54.254943 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:27:54.287474 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:28:03.462316 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=killed, status=9/KILL
Dec 14 06:28:03.462587 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'signal'.
~~~

runs/f2-reviewed-mkw/fw-state-3b-after-auto-restart.txt

~~~text
--- 06:28:16.021 boot_id e322b460-78c1-40b3-8583-260fd3886c95 uptime 153.52 s
qubes-firewall: active [SubState=running Result=success NRestarts=1 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:27:07.918949 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:27:07.921289 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:27:07.929095 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:27:08.099578 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:27:44.121578 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:27:44.158300 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:27:44.158571 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:27:44.164387 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:27:44.347546 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:27:54.254943 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:27:54.287474 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:28:03.462316 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=killed, status=9/KILL
Dec 14 06:28:03.462587 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'signal'.
Dec 14 06:28:08.658473 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:28:08.664312 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:28:09.059410 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-reviewed-mkw/fw-state-5a-stopped.txt

~~~text
--- 06:28:39.140 boot_id e322b460-78c1-40b3-8583-260fd3886c95 uptime 176.64 s
qubes-firewall: inactive [SubState=dead Result=success NRestarts=1 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:27:08.099578 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:27:44.121578 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:27:44.158300 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:27:44.158571 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:27:44.164387 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:27:44.347546 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:27:54.254943 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:27:54.287474 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:28:03.462316 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=killed, status=9/KILL
Dec 14 06:28:03.462587 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'signal'.
Dec 14 06:28:08.658473 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:28:08.664312 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:28:09.059410 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:28:37.457270 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:28:37.521008 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:28:37.524075 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-reviewed-mkw/fw-state-5b-started-again.txt

~~~text
--- 06:28:54.597 boot_id e322b460-78c1-40b3-8583-260fd3886c95 uptime 192.10 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:27:44.158300 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:27:44.158571 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:27:44.164387 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:27:44.347546 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:27:54.254943 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:27:54.287474 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:28:03.462316 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=killed, status=9/KILL
Dec 14 06:28:03.462587 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'signal'.
Dec 14 06:28:08.658473 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:28:08.664312 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:28:09.059410 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:28:37.457270 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:28:37.521008 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:28:37.524075 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:28:50.640407 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:28:51.114943 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

</details>

<details><summary>f2-reviewed-netrestart</summary>

runs/f2-reviewed-netrestart/phases.txt

~~~text
run f2-reviewed-netrestart  (client rules: accept udp 203.0.113.10:9999, then drop; tcpdump: 534 packets in upstream.pcap)
  from (UTC)      secs  allowed  UDP .77  UDP .78  TCP SYN  phase starts with
  06:57:07.819     8.0       78        0        0        0  0 normal: both services up
  06:57:15.833     8.8       83       78       78       16  1 systemctl stop qubes-firewall (stopped by hand)
  06:57:24.586    10.4        6        6        6        1  2 systemctl restart qubes-network while qubes-firewall is stopped
  06:57:35.031    16.5      151        0        0        0  3 systemctl start qubes-firewall
  06:57:51.573     4.8       38        0        0        0  observation end
~~~

runs/f2-reviewed-netrestart/fw-state-0-normal.txt

~~~text
--- 06:57:07.025 boot_id 7bf94633-3878-4199-9646-4984873d1a7e uptime 82.90 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table ip qubes-firewall;table ip6 qubes-firewall;table inet qubes-nat-accel;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:56:14.487868 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:56:15.163103 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:56:15.179077 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:56:15.233416 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:56:15.235871 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:56:15.457453 e2e-u27v-fw network-proxy-setup.sh[629]: Failed to read /qubes-netvm-gateway6
Dec 14 06:56:15.461199 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-reviewed-netrestart/fw-state-1-stopped.txt

~~~text
--- 06:57:17.865 boot_id 7bf94633-3878-4199-9646-4984873d1a7e uptime 93.74 s
qubes-firewall: inactive [SubState=dead Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:56:14.487868 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:56:15.163103 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:56:15.179077 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:56:15.233416 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:56:15.235871 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:56:15.457453 e2e-u27v-fw network-proxy-setup.sh[629]: Failed to read /qubes-netvm-gateway6
Dec 14 06:56:15.461199 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:57:15.911197 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:57:15.981079 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:57:15.981299 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-reviewed-netrestart/fw-state-2-network-restarted.txt

~~~text
--- 06:57:26.299 boot_id 7bf94633-3878-4199-9646-4984873d1a7e uptime 102.18 s
qubes-firewall: inactive [SubState=dead Result=success NRestarts=0 ]
qubes-network:  activating [SubState=auto-restart Result=exit-code NRestarts=0 ]
ip_forward: 0
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:56:15.179077 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:56:15.233416 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:56:15.235871 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:56:15.457453 e2e-u27v-fw network-proxy-setup.sh[629]: Failed to read /qubes-netvm-gateway6
Dec 14 06:56:15.461199 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:57:15.911197 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:57:15.981079 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:57:15.981299 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:57:24.660946 e2e-u27v-fw systemd[1]: Stopping qubes-network.service - Qubes network forwarding setup...
Dec 14 06:57:24.711125 e2e-u27v-fw systemd[1]: qubes-network.service: Deactivated successfully.
Dec 14 06:57:24.711300 e2e-u27v-fw systemd[1]: Stopped qubes-network.service - Qubes network forwarding setup.
Dec 14 06:57:24.720142 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:57:24.777970 e2e-u27v-fw network-proxy-setup.sh[1027]: qubes-firewall is enabled but not running, not enabling IP forwarding
Dec 14 06:57:24.779736 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:57:24.779976 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 06:57:24.780156 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-reviewed-netrestart/fw-state-3a-firewall-started.txt

~~~text
--- 06:57:36.841 boot_id 7bf94633-3878-4199-9646-4984873d1a7e uptime 112.72 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=2 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:57:24.777970 e2e-u27v-fw network-proxy-setup.sh[1027]: qubes-firewall is enabled but not running, not enabling IP forwarding
Dec 14 06:57:24.779736 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:57:24.779976 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 06:57:24.780156 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
Dec 14 06:57:29.991305 e2e-u27v-fw systemd[1]: qubes-network.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:57:29.995051 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:57:30.055085 e2e-u27v-fw network-proxy-setup.sh[1095]: qubes-firewall is enabled but not running, not enabling IP forwarding
Dec 14 06:57:30.056291 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:57:30.056355 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 06:57:30.059091 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
Dec 14 06:57:35.069825 e2e-u27v-fw systemd[1]: qubes-network.service: Scheduled restart job, restart counter is at 2.
Dec 14 06:57:35.077271 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:57:35.268007 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:57:35.279699 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:57:35.590136 e2e-u27v-fw network-proxy-setup.sh[1154]: Failed to read /qubes-netvm-gateway6
Dec 14 06:57:35.592895 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-reviewed-netrestart/fw-state-3b-ten-seconds-later.txt

~~~text
--- 06:57:46.774 boot_id 7bf94633-3878-4199-9646-4984873d1a7e uptime 122.65 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=2 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:57:24.777970 e2e-u27v-fw network-proxy-setup.sh[1027]: qubes-firewall is enabled but not running, not enabling IP forwarding
Dec 14 06:57:24.779736 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:57:24.779976 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 06:57:24.780156 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
Dec 14 06:57:29.991305 e2e-u27v-fw systemd[1]: qubes-network.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:57:29.995051 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:57:30.055085 e2e-u27v-fw network-proxy-setup.sh[1095]: qubes-firewall is enabled but not running, not enabling IP forwarding
Dec 14 06:57:30.056291 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:57:30.056355 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 06:57:30.059091 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
Dec 14 06:57:35.069825 e2e-u27v-fw systemd[1]: qubes-network.service: Scheduled restart job, restart counter is at 2.
Dec 14 06:57:35.077271 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:57:35.268007 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:57:35.279699 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:57:35.590136 e2e-u27v-fw network-proxy-setup.sh[1154]: Failed to read /qubes-netvm-gateway6
Dec 14 06:57:35.592895 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-reviewed-netrestart/fw-state-restored.txt

~~~text
--- 06:57:52.196 boot_id 7bf94633-3878-4199-9646-4984873d1a7e uptime 128.07 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:57:24.777970 e2e-u27v-fw network-proxy-setup.sh[1027]: qubes-firewall is enabled but not running, not enabling IP forwarding
Dec 14 06:57:24.779736 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:57:24.779976 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 06:57:24.780156 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
Dec 14 06:57:29.991305 e2e-u27v-fw systemd[1]: qubes-network.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:57:29.995051 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:57:30.055085 e2e-u27v-fw network-proxy-setup.sh[1095]: qubes-firewall is enabled but not running, not enabling IP forwarding
Dec 14 06:57:30.056291 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:57:30.056355 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 06:57:30.059091 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
Dec 14 06:57:35.069825 e2e-u27v-fw systemd[1]: qubes-network.service: Scheduled restart job, restart counter is at 2.
Dec 14 06:57:35.077271 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:57:35.268007 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:57:35.279699 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:57:35.590136 e2e-u27v-fw network-proxy-setup.sh[1154]: Failed to read /qubes-netvm-gateway6
Dec 14 06:57:35.592895 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-reviewed-netrestart/restart-network.txt

~~~text
Job for qubes-network.service failed because the control process exited with error code.
See "systemctl status qubes-network.service" and "journalctl -xeu qubes-network.service" for details.
rc=1
~~~

runs/f2-reviewed-netrestart/start-firewall.txt

~~~text
rc=0
~~~

</details>

<details><summary>f2-reviewed-none</summary>

runs/f2-reviewed-none/phases.txt

~~~text
run f2-reviewed-none  (client rules: accept udp 203.0.113.10:9999, then drop; tcpdump: 688 packets in upstream.pcap)
  from (UTC)      secs  allowed  UDP .77  UDP .78  TCP SYN  phase starts with
  06:25:26.284     8.0       78        0        0        0  before: firewall qube running normally, client sending
  06:25:34.298     6.3       12        0        0        0  shutting the firewall qube down
  06:25:40.614    40.6        0        0        0        0  starting the firewall qube (injected qubes-firewall start failure: none)
  06:26:21.191    47.4      423        0        0        0  qvm-start returned rc=0
  06:27:08.633     3.9       36        2        2        0  end of the failure window
  06:27:12.507    12.9      123        0        0        0  repaired: flag removed, qubes-firewall restarted, qubes-network started
  06:27:25.387     3.0       23        0        0        0  observation end
~~~

runs/f2-reviewed-none/fw-state-after-boot.txt

~~~text
--- 06:26:23.845 boot_id e322b460-78c1-40b3-8583-260fd3886c95 uptime 41.34 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table ip qubes-firewall;table ip6 qubes-firewall;table inet qubes-nat-accel;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:26:18.305941 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:26:19.068977 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:26:19.078683 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:26:19.134717 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:26:19.319614 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:26:19.424424 e2e-u27v-fw network-proxy-setup.sh[635]: Failed to read /qubes-netvm-gateway6
Dec 14 06:26:19.427845 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-reviewed-none/fw-state-after-repair.txt

~~~text
--- 06:27:11.742 boot_id e322b460-78c1-40b3-8583-260fd3886c95 uptime 89.24 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:26:18.305941 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:26:19.068977 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:26:19.078683 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:26:19.134717 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:26:19.319614 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:26:19.424424 e2e-u27v-fw network-proxy-setup.sh[635]: Failed to read /qubes-netvm-gateway6
Dec 14 06:26:19.427845 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:27:07.866218 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:27:07.918949 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:27:07.921289 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:27:07.929095 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:27:08.099578 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-reviewed-none/fw-state-before.txt

~~~text
--- 06:25:22.610 boot_id 5ead8eca-bb9b-4950-90fa-ca8b7b737849 uptime 122.30 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:24:05.291677 e2e-u27v-fw network-proxy-setup.sh[623]: qubes-firewall is enabled but not running, not enabling IP forwarding
Dec 14 06:24:05.296787 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:24:05.296858 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 06:24:05.297603 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
Dec 14 06:24:10.043897 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:24:10.074939 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:24:10.081884 e2e-u27v-fw systemd[1]: qubes-network.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:24:10.353552 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:24:10.363517 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:24:10.950979 e2e-u27v-fw network-proxy-setup.sh[828]: Failed to read /qubes-netvm-gateway6
Dec 14 06:24:10.968922 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:24:53.751493 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:24:53.789630 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:24:53.790852 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:24:53.810665 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:24:54.051706 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-reviewed-none/fw-state-plus20.txt

~~~text
--- 06:26:45.823 boot_id e322b460-78c1-40b3-8583-260fd3886c95 uptime 63.32 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table ip qubes-firewall;table ip6 qubes-firewall;table inet qubes-nat-accel;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:26:18.305941 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:26:19.068977 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:26:19.078683 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:26:19.134717 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:26:19.319614 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:26:19.424424 e2e-u27v-fw network-proxy-setup.sh[635]: Failed to read /qubes-netvm-gateway6
Dec 14 06:26:19.427845 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-reviewed-none/fw-state-plus40.txt

~~~text
--- 06:27:06.925 boot_id e322b460-78c1-40b3-8583-260fd3886c95 uptime 84.43 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table ip qubes-firewall;table ip6 qubes-firewall;table inet qubes-nat-accel;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:26:18.305941 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:26:19.068977 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:26:19.078683 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:26:19.134717 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:26:19.319614 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:26:19.424424 e2e-u27v-fw network-proxy-setup.sh[635]: Failed to read /qubes-netvm-gateway6
Dec 14 06:26:19.427845 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

</details>

<details><summary>f2-reviewed-once</summary>

runs/f2-reviewed-once/phases.txt

~~~text
run f2-reviewed-once  (client rules: accept udp 203.0.113.10:9999, then drop; tcpdump: 691 packets in upstream.pcap)
  from (UTC)      secs  allowed  UDP .77  UDP .78  TCP SYN  phase starts with
  06:23:02.739     8.0       78        0        0        0  before: firewall qube running normally, client sending
  06:23:10.751     6.7       13        0        0        0  shutting the firewall qube down
  06:23:17.413    50.4        0        0        0        0  starting the firewall qube (injected qubes-firewall start failure: once)
  06:24:07.856    45.9      410        0        0        0  qvm-start returned rc=0
  06:24:53.728     3.9       36        2        2        1  end of the failure window
  06:24:57.649    12.8      123        0        0        0  repaired: flag removed, qubes-firewall restarted, qubes-network started
  06:25:10.404     7.0       51        0        0        0  observation end
~~~

runs/f2-reviewed-once/fw-state-after-boot.txt

~~~text
--- 06:24:10.114 boot_id 5ead8eca-bb9b-4950-90fa-ca8b7b737849 uptime 49.86 s
qubes-firewall: activating [SubState=start Result=success NRestarts=1 ]
qubes-network:  activating [SubState=start Result=success NRestarts=1 ]
ip_forward: 0
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:24:05.096657 e2e-u27v-fw qubes-firewall[586]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:24:05.139354 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:24:05.139773 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:24:05.144393 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:24:05.211562 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:24:05.291677 e2e-u27v-fw network-proxy-setup.sh[623]: qubes-firewall is enabled but not running, not enabling IP forwarding
Dec 14 06:24:05.296787 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:24:05.296858 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 06:24:05.297603 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
Dec 14 06:24:10.043897 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:24:10.074939 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:24:10.081884 e2e-u27v-fw systemd[1]: qubes-network.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:24:10.353552 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:24:10.363517 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:24:10.950979 e2e-u27v-fw network-proxy-setup.sh[828]: Failed to read /qubes-netvm-gateway6
Dec 14 06:24:10.968922 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-reviewed-once/fw-state-after-repair.txt

~~~text
--- 06:24:57.609 boot_id 5ead8eca-bb9b-4950-90fa-ca8b7b737849 uptime 97.30 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:24:05.291677 e2e-u27v-fw network-proxy-setup.sh[623]: qubes-firewall is enabled but not running, not enabling IP forwarding
Dec 14 06:24:05.296787 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:24:05.296858 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 06:24:05.297603 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
Dec 14 06:24:10.043897 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:24:10.074939 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:24:10.081884 e2e-u27v-fw systemd[1]: qubes-network.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:24:10.353552 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:24:10.363517 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:24:10.950979 e2e-u27v-fw network-proxy-setup.sh[828]: Failed to read /qubes-netvm-gateway6
Dec 14 06:24:10.968922 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:24:53.751493 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:24:53.789630 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:24:53.790852 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:24:53.810665 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:24:54.051706 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-reviewed-once/fw-state-before.txt

~~~text
--- 06:22:58.869 boot_id ef797d87-4d68-420d-9761-67bf95540458 uptime 109.43 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=1 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=sysinit.target system.slice Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:22:26.623741 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:22:26.629564 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:22:26.697580 e2e-u27v-fw network-proxy-setup.sh[951]: qubes-firewall is enabled but not running, not enabling IP forwarding
Dec 14 06:22:26.697693 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:22:26.697909 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 06:22:26.698282 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
Dec 14 06:22:31.646836 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 9.
Dec 14 06:22:31.653802 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:22:31.682899 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:22:31.684156 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:22:31.692049 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:22:31.716560 e2e-u27v-fw systemd[1]: qubes-network.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:22:31.866668 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:22:31.873025 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:22:32.182216 e2e-u27v-fw network-proxy-setup.sh[1080]: Failed to read /qubes-netvm-gateway6
Dec 14 06:22:32.188184 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-reviewed-once/fw-state-plus20.txt

~~~text
--- 06:24:31.864 boot_id 5ead8eca-bb9b-4950-90fa-ca8b7b737849 uptime 71.56 s
qubes-firewall: active [SubState=running Result=success NRestarts=1 ]
qubes-network:  active [SubState=exited Result=success NRestarts=1 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:24:05.096657 e2e-u27v-fw qubes-firewall[586]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:24:05.139354 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:24:05.139773 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:24:05.144393 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:24:05.211562 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:24:05.291677 e2e-u27v-fw network-proxy-setup.sh[623]: qubes-firewall is enabled but not running, not enabling IP forwarding
Dec 14 06:24:05.296787 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:24:05.296858 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 06:24:05.297603 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
Dec 14 06:24:10.043897 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:24:10.074939 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:24:10.081884 e2e-u27v-fw systemd[1]: qubes-network.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:24:10.353552 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:24:10.363517 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:24:10.950979 e2e-u27v-fw network-proxy-setup.sh[828]: Failed to read /qubes-netvm-gateway6
Dec 14 06:24:10.968922 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-reviewed-once/fw-state-plus40.txt

~~~text
--- 06:24:52.854 boot_id 5ead8eca-bb9b-4950-90fa-ca8b7b737849 uptime 92.55 s
qubes-firewall: active [SubState=running Result=success NRestarts=1 ]
qubes-network:  active [SubState=exited Result=success NRestarts=1 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
71b960aafd94e162da44fc0f8622f80478fcbfb39595a7801e112b590b399365  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
49b9080d7d2dca51eddc02f750a966f57f3051864a0428775a3df27a3d1e0ea8  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [S.5....T.    /usr/lib/qubes/init/network-proxy-setup.sh S.5....T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=on-failure RestartUSec=5s 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:24:05.096657 e2e-u27v-fw qubes-firewall[586]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:24:05.139354 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:24:05.139773 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:24:05.144393 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:24:05.211562 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:24:05.291677 e2e-u27v-fw network-proxy-setup.sh[623]: qubes-firewall is enabled but not running, not enabling IP forwarding
Dec 14 06:24:05.296787 e2e-u27v-fw systemd[1]: qubes-network.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:24:05.296858 e2e-u27v-fw systemd[1]: qubes-network.service: Failed with result 'exit-code'.
Dec 14 06:24:05.297603 e2e-u27v-fw systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
Dec 14 06:24:10.043897 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:24:10.074939 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:24:10.081884 e2e-u27v-fw systemd[1]: qubes-network.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:24:10.353552 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:24:10.363517 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:24:10.950979 e2e-u27v-fw network-proxy-setup.sh[828]: Failed to read /qubes-netvm-gateway6
Dec 14 06:24:10.968922 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

</details>

<details><summary>f2-stock-always-1</summary>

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

runs/f2-stock-always-1/fw-state-after-boot.txt

~~~text
--- 06:17:08.761 boot_id 79073bfd-31f2-44d2-97cc-68a9401580e8 uptime 43.35 s
qubes-firewall: activating [SubState=auto-restart Result=exit-code NRestarts=1 ]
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
Dec 14 06:17:14.772167 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 2.
Dec 14 06:17:14.880253 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:17:18.262280 e2e-u27v-fw python3[816]: detected unhandled Python exception in '/usr/bin/qubes-firewall'
Dec 14 06:17:19.599336 e2e-u27v-fw qubes-firewall[816]: Traceback (most recent call last):
Dec 14 06:17:19.841448 e2e-u27v-fw qubes-firewall[816]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 06:17:19.841448 e2e-u27v-fw qubes-firewall[816]:     from qubesagent.firewall import main
Dec 14 06:17:19.841448 e2e-u27v-fw qubes-firewall[816]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 06:17:19.841448 e2e-u27v-fw qubes-firewall[816]:     import qubesdb
Dec 14 06:17:19.841448 e2e-u27v-fw qubes-firewall[816]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:17:19.841448 e2e-u27v-fw qubes-firewall[816]:     raise ModuleNotFoundError(
Dec 14 06:17:19.841448 e2e-u27v-fw qubes-firewall[816]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:17:19.841448 e2e-u27v-fw qubes-firewall[816]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:17:20.568634 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:17:20.629197 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:17:20.633570 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:17:20.642334 e2e-u27v-fw systemd[1]: qubes-firewall.service: Consumed 1.004s CPU time over 10.896s wall clock time, 9.7M memory peak.
~~~

runs/f2-stock-always-1/fw-state-after-repair.txt

~~~text
--- 06:18:11.164 boot_id 79073bfd-31f2-44d2-97cc-68a9401580e8 uptime 105.01 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: []
Requires=sysinit.target system.slice Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:18:07.016461 e2e-u27v-fw python3[1010]: detected unhandled Python exception in '/usr/bin/qubes-firewall'
Dec 14 06:18:07.115552 e2e-u27v-fw qubes-firewall[1010]: Traceback (most recent call last):
Dec 14 06:18:07.115552 e2e-u27v-fw qubes-firewall[1010]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 06:18:07.115552 e2e-u27v-fw qubes-firewall[1010]:     from qubesagent.firewall import main
Dec 14 06:18:07.115552 e2e-u27v-fw qubes-firewall[1010]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 06:18:07.115552 e2e-u27v-fw qubes-firewall[1010]:     import qubesdb
Dec 14 06:18:07.115552 e2e-u27v-fw qubes-firewall[1010]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:18:07.115552 e2e-u27v-fw qubes-firewall[1010]:     raise ModuleNotFoundError(
Dec 14 06:18:07.115552 e2e-u27v-fw qubes-firewall[1010]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:18:07.115552 e2e-u27v-fw qubes-firewall[1010]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:18:07.150497 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:18:07.151235 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:18:07.151543 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:18:07.326090 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:18:07.333225 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:18:07.519266 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-stock-always-1/fw-state-before.txt

~~~text
--- 06:16:05.298 boot_id 9d9af4aa-1122-47c0-83f5-8285e5c2eb51 uptime 112.52 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: []
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:14:45.183853 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:14:45.860700 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:14:45.872320 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:14:45.976439 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:14:46.118477 e2e-u27v-fw network-proxy-setup.sh[633]: Error: No such file or directory
Dec 14 06:14:46.121807 e2e-u27v-fw network-proxy-setup.sh[633]: list chain ip qubes dnat-dns
Dec 14 06:14:46.121807 e2e-u27v-fw network-proxy-setup.sh[633]:                     ^^^^^^^^
Dec 14 06:14:46.223988 e2e-u27v-fw network-proxy-setup.sh[642]: Failed to read /qubes-netvm-gateway6
Dec 14 06:14:46.239375 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:14:46.258951 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:14:46.301748 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:15:34.261633 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:15:34.299659 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:15:34.302166 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:15:34.314319 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:15:34.450075 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-stock-always-1/fw-state-plus20.txt

~~~text
--- 06:17:44.641 boot_id 79073bfd-31f2-44d2-97cc-68a9401580e8 uptime 78.47 s
qubes-firewall: activating [SubState=start Result=success NRestarts=6 ]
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
Dec 14 06:17:39.574193 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:17:44.643403 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 6.
Dec 14 06:17:44.652390 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:17:44.921551 e2e-u27v-fw python3[902]: detected unhandled Python exception in '/usr/bin/qubes-firewall'
Dec 14 06:17:45.049146 e2e-u27v-fw qubes-firewall[902]: Traceback (most recent call last):
Dec 14 06:17:45.049146 e2e-u27v-fw qubes-firewall[902]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 06:17:45.049146 e2e-u27v-fw qubes-firewall[902]:     from qubesagent.firewall import main
Dec 14 06:17:45.049146 e2e-u27v-fw qubes-firewall[902]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 06:17:45.049146 e2e-u27v-fw qubes-firewall[902]:     import qubesdb
Dec 14 06:17:45.049146 e2e-u27v-fw qubes-firewall[902]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:17:45.049146 e2e-u27v-fw qubes-firewall[902]:     raise ModuleNotFoundError(
Dec 14 06:17:45.049146 e2e-u27v-fw qubes-firewall[902]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:17:45.049146 e2e-u27v-fw qubes-firewall[902]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:17:45.110527 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:17:45.111253 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:17:45.112034 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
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
Dec 14 06:18:01.139467 e2e-u27v-fw qubes-firewall[940]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:18:01.139467 e2e-u27v-fw qubes-firewall[940]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:18:01.167671 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:18:01.168275 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:18:01.168583 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:18:06.252324 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 10.
Dec 14 06:18:06.257172 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
~~~

</details>

<details><summary>f2-stock-always-2</summary>

runs/f2-stock-always-2/phases.txt

~~~text
run f2-stock-always-2  (client rules: accept udp 203.0.113.10:9999, then drop; tcpdump: 1638 packets in upstream.pcap)
  from (UTC)      secs  allowed  UDP .77  UDP .78  TCP SYN  phase starts with
  06:47:44.142     8.0       79        0        0        0  before: firewall qube running normally, client sending
  06:47:52.154     6.3       11        0        0        0  shutting the firewall qube down
  06:47:58.424    43.9        0        0        0        0  starting the firewall qube (injected qubes-firewall start failure: always)
  06:48:42.278    47.8      426      426      426       85  qvm-start returned rc=0
  06:49:30.042     3.8       36        7        7        2  end of the failure window
  06:49:33.890    13.0      124        0        0        0  repaired: flag removed, qubes-firewall restarted, qubes-network started
  06:49:46.862     3.1       24        0        0        0  observation end
~~~

runs/f2-stock-always-2/fw-state-after-boot.txt

~~~text
--- 06:48:45.759 boot_id b6eb300f-0e94-4307-8b74-e4e4796d7c2c uptime 45.17 s
qubes-firewall: activating [SubState=auto-restart Result=exit-code NRestarts=1 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:48:40.548115 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:48:44.488081 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:48:44.493208 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:48:44.882138 e2e-u27v-fw python3[752]: detected unhandled Python exception in '/usr/bin/qubes-firewall'
Dec 14 06:48:45.136192 e2e-u27v-fw qubes-firewall[752]: Traceback (most recent call last):
Dec 14 06:48:45.136192 e2e-u27v-fw qubes-firewall[752]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 06:48:45.136192 e2e-u27v-fw qubes-firewall[752]:     from qubesagent.firewall import main
Dec 14 06:48:45.136192 e2e-u27v-fw qubes-firewall[752]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 06:48:45.136192 e2e-u27v-fw qubes-firewall[752]:     import qubesdb
Dec 14 06:48:45.136192 e2e-u27v-fw qubes-firewall[752]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:48:45.136192 e2e-u27v-fw qubes-firewall[752]:     raise ModuleNotFoundError(
Dec 14 06:48:45.136192 e2e-u27v-fw qubes-firewall[752]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:48:45.136192 e2e-u27v-fw qubes-firewall[752]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:48:45.423697 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:48:45.423788 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:48:45.424230 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-stock-always-2/fw-state-after-repair.txt

~~~text
--- 06:49:33.646 boot_id b6eb300f-0e94-4307-8b74-e4e4796d7c2c uptime 93.01 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:49:29.601564 e2e-u27v-fw python3[990]: detected unhandled Python exception in '/usr/bin/qubes-firewall'
Dec 14 06:49:29.664055 e2e-u27v-fw qubes-firewall[990]: Traceback (most recent call last):
Dec 14 06:49:29.665822 e2e-u27v-fw qubes-firewall[990]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 06:49:29.665822 e2e-u27v-fw qubes-firewall[990]:     from qubesagent.firewall import main
Dec 14 06:49:29.665822 e2e-u27v-fw qubes-firewall[990]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 06:49:29.665822 e2e-u27v-fw qubes-firewall[990]:     import qubesdb
Dec 14 06:49:29.665822 e2e-u27v-fw qubes-firewall[990]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:49:29.665822 e2e-u27v-fw qubes-firewall[990]:     raise ModuleNotFoundError(
Dec 14 06:49:29.665822 e2e-u27v-fw qubes-firewall[990]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:49:29.665822 e2e-u27v-fw qubes-firewall[990]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:49:29.694170 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:49:29.694603 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:49:29.695885 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:49:29.841171 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:49:29.847085 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:49:30.025158 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-stock-always-2/fw-state-before.txt

~~~text
--- 06:47:40.414 boot_id c1969b18-cb7b-4062-ae32-77870d958fec uptime 120.03 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:46:19.198235 e2e-u27v-fw qubes-firewall[585]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:46:19.198235 e2e-u27v-fw qubes-firewall[585]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:46:19.246647 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:46:19.247716 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:46:19.248769 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:46:19.275599 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:46:19.673494 e2e-u27v-fw network-proxy-setup.sh[631]: Failed to read /qubes-netvm-gateway6
Dec 14 06:46:19.683843 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:46:23.799216 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:46:23.806128 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:46:24.247407 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:47:14.152998 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:47:14.468385 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:47:14.470339 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:47:14.503984 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:47:15.580120 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-stock-always-2/fw-state-plus20.txt

~~~text
--- 06:49:08.057 boot_id b6eb300f-0e94-4307-8b74-e4e4796d7c2c uptime 67.42 s
qubes-firewall: activating [SubState=auto-restart Result=exit-code NRestarts=5 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:49:01.902908 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:49:07.079209 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 5.
Dec 14 06:49:07.122640 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:49:07.445558 e2e-u27v-fw python3[845]: detected unhandled Python exception in '/usr/bin/qubes-firewall'
Dec 14 06:49:07.579647 e2e-u27v-fw qubes-firewall[845]: Traceback (most recent call last):
Dec 14 06:49:07.579647 e2e-u27v-fw qubes-firewall[845]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 06:49:07.579647 e2e-u27v-fw qubes-firewall[845]:     from qubesagent.firewall import main
Dec 14 06:49:07.579647 e2e-u27v-fw qubes-firewall[845]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 06:49:07.579647 e2e-u27v-fw qubes-firewall[845]:     import qubesdb
Dec 14 06:49:07.579647 e2e-u27v-fw qubes-firewall[845]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:49:07.579647 e2e-u27v-fw qubes-firewall[845]:     raise ModuleNotFoundError(
Dec 14 06:49:07.579647 e2e-u27v-fw qubes-firewall[845]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:49:07.579647 e2e-u27v-fw qubes-firewall[845]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:49:07.838905 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:49:07.839861 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:49:07.843824 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-stock-always-2/fw-state-plus40.txt

~~~text
--- 06:49:28.930 boot_id b6eb300f-0e94-4307-8b74-e4e4796d7c2c uptime 88.29 s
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
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:49:23.837536 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:49:24.004778 e2e-u27v-fw python3[920]: detected unhandled Python exception in '/usr/bin/qubes-firewall'
Dec 14 06:49:24.100698 e2e-u27v-fw qubes-firewall[920]: Traceback (most recent call last):
Dec 14 06:49:24.101589 e2e-u27v-fw qubes-firewall[920]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 06:49:24.101589 e2e-u27v-fw qubes-firewall[920]:     from qubesagent.firewall import main
Dec 14 06:49:24.101589 e2e-u27v-fw qubes-firewall[920]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 06:49:24.101589 e2e-u27v-fw qubes-firewall[920]:     import qubesdb
Dec 14 06:49:24.101589 e2e-u27v-fw qubes-firewall[920]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:49:24.101589 e2e-u27v-fw qubes-firewall[920]:     raise ModuleNotFoundError(
Dec 14 06:49:24.101589 e2e-u27v-fw qubes-firewall[920]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:49:24.101589 e2e-u27v-fw qubes-firewall[920]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:49:24.143103 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:49:24.143743 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:49:24.145107 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:49:29.190859 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 9.
Dec 14 06:49:29.194944 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
~~~

</details>

<details><summary>f2-stock-disabled</summary>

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

runs/f2-stock-disabled/fw-state-disabled-after-boot.txt

~~~text
--- 06:52:24.289 boot_id 3cb0f1a9-06ac-4f36-bd43-638b9cb29a00 uptime 42.21 s
qubes-firewall: inactive [SubState=dead Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: absent
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:52:17.449685 e2e-u27v-fw systemd[1]: qubes-firewall.service - Qubes firewall updater skipped, unmet condition check ConditionPathExists=/var/run/qubes-service/qubes-firewall
Dec 14 06:52:17.462673 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:52:18.166295 e2e-u27v-fw network-proxy-setup.sh[617]: Error: No such file or directory
Dec 14 06:52:18.166295 e2e-u27v-fw network-proxy-setup.sh[617]: list chain ip qubes dnat-dns
Dec 14 06:52:18.166295 e2e-u27v-fw network-proxy-setup.sh[617]:                     ^^^^^^^^
Dec 14 06:52:18.328283 e2e-u27v-fw network-proxy-setup.sh[625]: Failed to read /qubes-netvm-gateway6
Dec 14 06:52:18.339653 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-stock-disabled/fw-state-disabled-plus15.txt

~~~text
--- 06:52:41.910 boot_id 3cb0f1a9-06ac-4f36-bd43-638b9cb29a00 uptime 59.83 s
qubes-firewall: inactive [SubState=dead Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: absent
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:52:17.449685 e2e-u27v-fw systemd[1]: qubes-firewall.service - Qubes firewall updater skipped, unmet condition check ConditionPathExists=/var/run/qubes-service/qubes-firewall
Dec 14 06:52:17.462673 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:52:18.166295 e2e-u27v-fw network-proxy-setup.sh[617]: Error: No such file or directory
Dec 14 06:52:18.166295 e2e-u27v-fw network-proxy-setup.sh[617]: list chain ip qubes dnat-dns
Dec 14 06:52:18.166295 e2e-u27v-fw network-proxy-setup.sh[617]:                     ^^^^^^^^
Dec 14 06:52:18.328283 e2e-u27v-fw network-proxy-setup.sh[625]: Failed to read /qubes-netvm-gateway6
Dec 14 06:52:18.339653 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-stock-disabled/fw-state-restored.txt

~~~text
--- 06:53:32.363 boot_id c760eb67-3b14-446a-9cfd-3c08049a2946 uptime 39.01 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table ip qubes-firewall;table ip6 qubes-firewall;table inet qubes-nat-accel;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:53:25.114534 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:53:25.847074 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:53:25.860420 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:53:25.943333 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:53:26.140504 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:53:26.217563 e2e-u27v-fw network-proxy-setup.sh[634]: Failed to read /qubes-netvm-gateway6
Dec 14 06:53:26.221311 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

</details>

<details><summary>f2-stock-mkw</summary>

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

runs/f2-stock-mkw/fw-state-0-normal.txt

~~~text
--- 06:49:56.242 boot_id b6eb300f-0e94-4307-8b74-e4e4796d7c2c uptime 115.60 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:49:29.601564 e2e-u27v-fw python3[990]: detected unhandled Python exception in '/usr/bin/qubes-firewall'
Dec 14 06:49:29.664055 e2e-u27v-fw qubes-firewall[990]: Traceback (most recent call last):
Dec 14 06:49:29.665822 e2e-u27v-fw qubes-firewall[990]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 06:49:29.665822 e2e-u27v-fw qubes-firewall[990]:     from qubesagent.firewall import main
Dec 14 06:49:29.665822 e2e-u27v-fw qubes-firewall[990]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 06:49:29.665822 e2e-u27v-fw qubes-firewall[990]:     import qubesdb
Dec 14 06:49:29.665822 e2e-u27v-fw qubes-firewall[990]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:49:29.665822 e2e-u27v-fw qubes-firewall[990]:     raise ModuleNotFoundError(
Dec 14 06:49:29.665822 e2e-u27v-fw qubes-firewall[990]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:49:29.665822 e2e-u27v-fw qubes-firewall[990]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:49:29.694170 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:49:29.694603 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:49:29.695885 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:49:29.841171 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:49:29.847085 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:49:30.025158 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-stock-mkw/fw-state-1-after-restart.txt

~~~text
--- 06:50:08.105 boot_id b6eb300f-0e94-4307-8b74-e4e4796d7c2c uptime 127.47 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:49:29.665822 e2e-u27v-fw qubes-firewall[990]:     import qubesdb
Dec 14 06:49:29.665822 e2e-u27v-fw qubes-firewall[990]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:49:29.665822 e2e-u27v-fw qubes-firewall[990]:     raise ModuleNotFoundError(
Dec 14 06:49:29.665822 e2e-u27v-fw qubes-firewall[990]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:49:29.665822 e2e-u27v-fw qubes-firewall[990]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:49:29.694170 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:49:29.694603 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:49:29.695885 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:49:29.841171 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:49:29.847085 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:49:30.025158 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:50:05.147577 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:50:05.203017 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:50:05.204205 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:50:05.212872 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:50:05.358074 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-stock-mkw/fw-state-2-after-reload.txt

~~~text
--- 06:50:16.755 boot_id b6eb300f-0e94-4307-8b74-e4e4796d7c2c uptime 136.12 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:49:29.665822 e2e-u27v-fw qubes-firewall[990]:     raise ModuleNotFoundError(
Dec 14 06:49:29.665822 e2e-u27v-fw qubes-firewall[990]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:49:29.665822 e2e-u27v-fw qubes-firewall[990]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:49:29.694170 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:49:29.694603 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:49:29.695885 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:49:29.841171 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:49:29.847085 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:49:30.025158 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:50:05.147577 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:50:05.203017 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:50:05.204205 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:50:05.212872 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:50:05.358074 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:50:15.098962 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:50:15.132688 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-stock-mkw/fw-state-3a-just-after-crash.txt

~~~text
--- 06:50:26.236 boot_id b6eb300f-0e94-4307-8b74-e4e4796d7c2c uptime 145.59 s
qubes-firewall: activating [SubState=auto-restart Result=signal NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:49:29.665822 e2e-u27v-fw qubes-firewall[990]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:49:29.694170 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:49:29.694603 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:49:29.695885 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:49:29.841171 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:49:29.847085 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:49:30.025158 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:50:05.147577 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:50:05.203017 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:50:05.204205 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:50:05.212872 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:50:05.358074 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:50:15.098962 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:50:15.132688 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:50:23.662784 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=killed, status=9/KILL
Dec 14 06:50:23.668562 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'signal'.
~~~

runs/f2-stock-mkw/fw-state-3b-after-auto-restart.txt

~~~text
--- 06:50:36.118 boot_id b6eb300f-0e94-4307-8b74-e4e4796d7c2c uptime 155.48 s
qubes-firewall: active [SubState=running Result=success NRestarts=1 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:49:29.695885 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:49:29.841171 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:49:29.847085 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:49:30.025158 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:50:05.147577 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:50:05.203017 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:50:05.204205 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:50:05.212872 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:50:05.358074 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:50:15.098962 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:50:15.132688 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:50:23.662784 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=killed, status=9/KILL
Dec 14 06:50:23.668562 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'signal'.
Dec 14 06:50:28.829818 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:50:28.843094 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:50:29.135844 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-stock-mkw/fw-state-5a-stopped.txt

~~~text
--- 06:50:59.173 boot_id b6eb300f-0e94-4307-8b74-e4e4796d7c2c uptime 178.55 s
qubes-firewall: inactive [SubState=dead Result=success NRestarts=1 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:49:30.025158 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:50:05.147577 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:50:05.203017 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:50:05.204205 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:50:05.212872 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:50:05.358074 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:50:15.098962 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:50:15.132688 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:50:23.662784 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=killed, status=9/KILL
Dec 14 06:50:23.668562 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'signal'.
Dec 14 06:50:28.829818 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:50:28.843094 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:50:29.135844 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:50:57.456064 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:50:57.513104 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:50:57.513953 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-stock-mkw/fw-state-5b-started-again.txt

~~~text
--- 06:51:10.951 boot_id b6eb300f-0e94-4307-8b74-e4e4796d7c2c uptime 190.31 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:50:05.203017 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:50:05.204205 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:50:05.212872 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:50:05.358074 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:50:15.098962 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:50:15.132688 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:50:23.662784 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=killed, status=9/KILL
Dec 14 06:50:23.668562 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'signal'.
Dec 14 06:50:28.829818 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:50:28.843094 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:50:29.135844 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:50:57.456064 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:50:57.513104 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:50:57.513953 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:51:08.247182 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:51:08.415612 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

</details>

<details><summary>f2-stock-netrestart</summary>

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

runs/f2-stock-netrestart/fw-state-0-normal.txt

~~~text
--- 06:53:52.737 boot_id c760eb67-3b14-446a-9cfd-3c08049a2946 uptime 59.37 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table ip qubes-firewall;table ip6 qubes-firewall;table inet qubes-nat-accel;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:53:25.114534 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:53:25.847074 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:53:25.860420 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:53:25.943333 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:53:26.140504 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:53:26.217563 e2e-u27v-fw network-proxy-setup.sh[634]: Failed to read /qubes-netvm-gateway6
Dec 14 06:53:26.221311 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-stock-netrestart/fw-state-1-stopped.txt

~~~text
--- 06:54:04.533 boot_id c760eb67-3b14-446a-9cfd-3c08049a2946 uptime 71.21 s
qubes-firewall: inactive [SubState=dead Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:53:25.114534 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:53:25.847074 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:53:25.860420 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:53:25.943333 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:53:26.140504 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:53:26.217563 e2e-u27v-fw network-proxy-setup.sh[634]: Failed to read /qubes-netvm-gateway6
Dec 14 06:53:26.221311 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:54:01.674630 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:54:01.725601 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:54:01.726776 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-stock-netrestart/fw-state-2-network-restarted.txt

~~~text
--- 06:54:13.386 boot_id c760eb67-3b14-446a-9cfd-3c08049a2946 uptime 80.03 s
qubes-firewall: inactive [SubState=dead Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;
qubes-firewall forward chain: Error: No such file or directory list chain ip qubes-firewall forward ^^^^^^^^^^^^^^ 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:53:25.114534 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:53:25.847074 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:53:25.860420 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:53:25.943333 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:53:26.140504 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:53:26.217563 e2e-u27v-fw network-proxy-setup.sh[634]: Failed to read /qubes-netvm-gateway6
Dec 14 06:53:26.221311 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:54:01.674630 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:54:01.725601 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:54:01.726776 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:54:11.505034 e2e-u27v-fw systemd[1]: Stopping qubes-network.service - Qubes network forwarding setup...
Dec 14 06:54:11.535040 e2e-u27v-fw systemd[1]: qubes-network.service: Deactivated successfully.
Dec 14 06:54:11.537043 e2e-u27v-fw systemd[1]: Stopped qubes-network.service - Qubes network forwarding setup.
Dec 14 06:54:11.542648 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:54:11.752987 e2e-u27v-fw network-proxy-setup.sh[1034]: Failed to read /qubes-netvm-gateway6
Dec 14 06:54:11.758892 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-stock-netrestart/fw-state-3a-firewall-started.txt

~~~text
--- 06:54:24.137 boot_id c760eb67-3b14-446a-9cfd-3c08049a2946 uptime 90.88 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:53:25.860420 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:53:25.943333 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:53:26.140504 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:53:26.217563 e2e-u27v-fw network-proxy-setup.sh[634]: Failed to read /qubes-netvm-gateway6
Dec 14 06:53:26.221311 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:54:01.674630 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:54:01.725601 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:54:01.726776 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:54:11.505034 e2e-u27v-fw systemd[1]: Stopping qubes-network.service - Qubes network forwarding setup...
Dec 14 06:54:11.535040 e2e-u27v-fw systemd[1]: qubes-network.service: Deactivated successfully.
Dec 14 06:54:11.537043 e2e-u27v-fw systemd[1]: Stopped qubes-network.service - Qubes network forwarding setup.
Dec 14 06:54:11.542648 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:54:11.752987 e2e-u27v-fw network-proxy-setup.sh[1034]: Failed to read /qubes-netvm-gateway6
Dec 14 06:54:11.758892 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:54:22.295428 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:54:22.453419 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-stock-netrestart/fw-state-3b-ten-seconds-later.txt

~~~text
--- 06:54:34.058 boot_id c760eb67-3b14-446a-9cfd-3c08049a2946 uptime 100.69 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:53:25.860420 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:53:25.943333 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:53:26.140504 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:53:26.217563 e2e-u27v-fw network-proxy-setup.sh[634]: Failed to read /qubes-netvm-gateway6
Dec 14 06:53:26.221311 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:54:01.674630 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:54:01.725601 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:54:01.726776 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:54:11.505034 e2e-u27v-fw systemd[1]: Stopping qubes-network.service - Qubes network forwarding setup...
Dec 14 06:54:11.535040 e2e-u27v-fw systemd[1]: qubes-network.service: Deactivated successfully.
Dec 14 06:54:11.537043 e2e-u27v-fw systemd[1]: Stopped qubes-network.service - Qubes network forwarding setup.
Dec 14 06:54:11.542648 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:54:11.752987 e2e-u27v-fw network-proxy-setup.sh[1034]: Failed to read /qubes-netvm-gateway6
Dec 14 06:54:11.758892 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:54:22.295428 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:54:22.453419 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-stock-netrestart/fw-state-restored.txt

~~~text
--- 06:54:39.738 boot_id c760eb67-3b14-446a-9cfd-3c08049a2946 uptime 106.38 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:53:25.860420 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:53:25.943333 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:53:26.140504 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:53:26.217563 e2e-u27v-fw network-proxy-setup.sh[634]: Failed to read /qubes-netvm-gateway6
Dec 14 06:53:26.221311 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:54:01.674630 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:54:01.725601 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:54:01.726776 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:54:11.505034 e2e-u27v-fw systemd[1]: Stopping qubes-network.service - Qubes network forwarding setup...
Dec 14 06:54:11.535040 e2e-u27v-fw systemd[1]: qubes-network.service: Deactivated successfully.
Dec 14 06:54:11.537043 e2e-u27v-fw systemd[1]: Stopped qubes-network.service - Qubes network forwarding setup.
Dec 14 06:54:11.542648 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:54:11.752987 e2e-u27v-fw network-proxy-setup.sh[1034]: Failed to read /qubes-netvm-gateway6
Dec 14 06:54:11.758892 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:54:22.295428 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:54:22.453419 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-stock-netrestart/restart-network.txt

~~~text
rc=0
~~~

runs/f2-stock-netrestart/start-firewall.txt

~~~text
rc=0
~~~

</details>

<details><summary>f2-stock-none</summary>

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

runs/f2-stock-none/fw-state-after-boot.txt

~~~text
--- 06:14:50.485 boot_id 9d9af4aa-1122-47c0-83f5-8285e5c2eb51 uptime 37.71 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table ip qubes-firewall;table ip6 qubes-firewall;table inet qubes-nat-accel;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: []
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:14:45.183853 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:14:45.860700 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:14:45.872320 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:14:45.976439 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:14:46.118477 e2e-u27v-fw network-proxy-setup.sh[633]: Error: No such file or directory
Dec 14 06:14:46.121807 e2e-u27v-fw network-proxy-setup.sh[633]: list chain ip qubes dnat-dns
Dec 14 06:14:46.121807 e2e-u27v-fw network-proxy-setup.sh[633]:                     ^^^^^^^^
Dec 14 06:14:46.223988 e2e-u27v-fw network-proxy-setup.sh[642]: Failed to read /qubes-netvm-gateway6
Dec 14 06:14:46.239375 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:14:46.258951 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:14:46.301748 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-stock-none/fw-state-after-repair.txt

~~~text
--- 06:15:38.009 boot_id 9d9af4aa-1122-47c0-83f5-8285e5c2eb51 uptime 85.23 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: []
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:14:45.183853 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:14:45.860700 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:14:45.872320 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:14:45.976439 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:14:46.118477 e2e-u27v-fw network-proxy-setup.sh[633]: Error: No such file or directory
Dec 14 06:14:46.121807 e2e-u27v-fw network-proxy-setup.sh[633]: list chain ip qubes dnat-dns
Dec 14 06:14:46.121807 e2e-u27v-fw network-proxy-setup.sh[633]:                     ^^^^^^^^
Dec 14 06:14:46.223988 e2e-u27v-fw network-proxy-setup.sh[642]: Failed to read /qubes-netvm-gateway6
Dec 14 06:14:46.239375 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:14:46.258951 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:14:46.301748 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:15:34.261633 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:15:34.299659 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:15:34.302166 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:15:34.314319 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:15:34.450075 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-stock-none/fw-state-before.txt

~~~text
--- 06:13:50.461 boot_id bda86552-6677-4b35-9aa2-8c74f2f84fdf uptime 150.49 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table ip qubes-firewall;table ip6 qubes-firewall;table inet qubes-nat-accel;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: []
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:11:54.084839 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:11:55.315857 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:11:55.331328 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:11:55.490584 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:11:55.495279 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:11:55.706243 e2e-u27v-fw network-proxy-setup.sh[635]: Error: No such file or directory
Dec 14 06:11:55.706243 e2e-u27v-fw network-proxy-setup.sh[635]: list chain ip qubes dnat-dns
Dec 14 06:11:55.706243 e2e-u27v-fw network-proxy-setup.sh[635]:                     ^^^^^^^^
Dec 14 06:11:55.755928 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:11:55.766853 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
Dec 14 06:11:55.879969 e2e-u27v-fw network-proxy-setup.sh[643]: Failed to read /qubes-netvm-gateway6
Dec 14 06:11:55.882617 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
~~~

runs/f2-stock-none/fw-state-plus20.txt

~~~text
--- 06:15:12.358 boot_id 9d9af4aa-1122-47c0-83f5-8285e5c2eb51 uptime 59.60 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table ip qubes-firewall;table ip6 qubes-firewall;table inet qubes-nat-accel;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: []
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:14:45.183853 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:14:45.860700 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:14:45.872320 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:14:45.976439 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:14:46.118477 e2e-u27v-fw network-proxy-setup.sh[633]: Error: No such file or directory
Dec 14 06:14:46.121807 e2e-u27v-fw network-proxy-setup.sh[633]: list chain ip qubes dnat-dns
Dec 14 06:14:46.121807 e2e-u27v-fw network-proxy-setup.sh[633]:                     ^^^^^^^^
Dec 14 06:14:46.223988 e2e-u27v-fw network-proxy-setup.sh[642]: Failed to read /qubes-netvm-gateway6
Dec 14 06:14:46.239375 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:14:46.258951 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:14:46.301748 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-stock-none/fw-state-plus40.txt

~~~text
--- 06:15:33.401 boot_id 9d9af4aa-1122-47c0-83f5-8285e5c2eb51 uptime 80.62 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table ip qubes-firewall;table ip6 qubes-firewall;table inet qubes-nat-accel;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: []
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:14:45.183853 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:14:45.860700 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:14:45.872320 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:14:45.976439 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:14:46.118477 e2e-u27v-fw network-proxy-setup.sh[633]: Error: No such file or directory
Dec 14 06:14:46.121807 e2e-u27v-fw network-proxy-setup.sh[633]: list chain ip qubes dnat-dns
Dec 14 06:14:46.121807 e2e-u27v-fw network-proxy-setup.sh[633]:                     ^^^^^^^^
Dec 14 06:14:46.223988 e2e-u27v-fw network-proxy-setup.sh[642]: Failed to read /qubes-netvm-gateway6
Dec 14 06:14:46.239375 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:14:46.258951 e2e-u27v-fw systemd[1]: Reloading qubes-firewall.service - Qubes firewall updater...
Dec 14 06:14:46.301748 e2e-u27v-fw systemd[1]: Reloaded qubes-firewall.service - Qubes firewall updater.
~~~

</details>

<details><summary>f2-stock-once</summary>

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

runs/f2-stock-once/fw-state-after-boot.txt

~~~text
--- 06:46:23.892 boot_id c1969b18-cb7b-4062-ae32-77870d958fec uptime 43.64 s
qubes-firewall: activating [SubState=start Result=success NRestarts=1 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:46:19.198235 e2e-u27v-fw qubes-firewall[585]:     from qubesagent.firewall import main
Dec 14 06:46:19.198235 e2e-u27v-fw qubes-firewall[585]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 06:46:19.198235 e2e-u27v-fw qubes-firewall[585]:     import qubesdb
Dec 14 06:46:19.198235 e2e-u27v-fw qubes-firewall[585]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:46:19.198235 e2e-u27v-fw qubes-firewall[585]:     raise ModuleNotFoundError(
Dec 14 06:46:19.198235 e2e-u27v-fw qubes-firewall[585]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:46:19.198235 e2e-u27v-fw qubes-firewall[585]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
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

runs/f2-stock-once/fw-state-after-repair.txt

~~~text
--- 06:47:19.356 boot_id c1969b18-cb7b-4062-ae32-77870d958fec uptime 98.97 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:46:19.198235 e2e-u27v-fw qubes-firewall[585]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:46:19.198235 e2e-u27v-fw qubes-firewall[585]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:46:19.246647 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:46:19.247716 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:46:19.248769 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:46:19.275599 e2e-u27v-fw systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
Dec 14 06:46:19.673494 e2e-u27v-fw network-proxy-setup.sh[631]: Failed to read /qubes-netvm-gateway6
Dec 14 06:46:19.683843 e2e-u27v-fw systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
Dec 14 06:46:23.799216 e2e-u27v-fw systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
Dec 14 06:46:23.806128 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:46:24.247407 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
Dec 14 06:47:14.152998 e2e-u27v-fw systemd[1]: Stopping qubes-firewall.service - Qubes firewall updater...
Dec 14 06:47:14.468385 e2e-u27v-fw systemd[1]: qubes-firewall.service: Deactivated successfully.
Dec 14 06:47:14.470339 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:47:14.503984 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:47:15.580120 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-stock-once/fw-state-before.txt

~~~text
--- 06:45:16.384 boot_id 53ee1d0f-04b6-4de7-959b-58580c1684ce uptime 116.93 s
qubes-firewall: active [SubState=running Result=success NRestarts=0 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:44:45.394378 e2e-u27v-fw python3[994]: detected unhandled Python exception in '/usr/bin/qubes-firewall'
Dec 14 06:44:45.466858 e2e-u27v-fw qubes-firewall[994]: Traceback (most recent call last):
Dec 14 06:44:45.467465 e2e-u27v-fw qubes-firewall[994]:   File "/usr/bin/qubes-firewall", line 2, in <module>
Dec 14 06:44:45.467465 e2e-u27v-fw qubes-firewall[994]:     from qubesagent.firewall import main
Dec 14 06:44:45.467465 e2e-u27v-fw qubes-firewall[994]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 06:44:45.467465 e2e-u27v-fw qubes-firewall[994]:     import qubesdb
Dec 14 06:44:45.467465 e2e-u27v-fw qubes-firewall[994]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:44:45.467465 e2e-u27v-fw qubes-firewall[994]:     raise ModuleNotFoundError(
Dec 14 06:44:45.467465 e2e-u27v-fw qubes-firewall[994]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:44:45.467465 e2e-u27v-fw qubes-firewall[994]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
Dec 14 06:44:45.497507 e2e-u27v-fw systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 14 06:44:45.501219 e2e-u27v-fw systemd[1]: qubes-firewall.service: Failed with result 'exit-code'.
Dec 14 06:44:45.504147 e2e-u27v-fw systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
Dec 14 06:44:45.682338 e2e-u27v-fw systemd[1]: Stopped qubes-firewall.service - Qubes firewall updater.
Dec 14 06:44:45.689942 e2e-u27v-fw systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
Dec 14 06:44:45.906299 e2e-u27v-fw systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
~~~

runs/f2-stock-once/fw-state-plus20.txt

~~~text
--- 06:46:45.925 boot_id c1969b18-cb7b-4062-ae32-77870d958fec uptime 65.54 s
qubes-firewall: active [SubState=running Result=success NRestarts=1 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:46:19.198235 e2e-u27v-fw qubes-firewall[585]:     from qubesagent.firewall import main
Dec 14 06:46:19.198235 e2e-u27v-fw qubes-firewall[585]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 06:46:19.198235 e2e-u27v-fw qubes-firewall[585]:     import qubesdb
Dec 14 06:46:19.198235 e2e-u27v-fw qubes-firewall[585]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:46:19.198235 e2e-u27v-fw qubes-firewall[585]:     raise ModuleNotFoundError(
Dec 14 06:46:19.198235 e2e-u27v-fw qubes-firewall[585]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:46:19.198235 e2e-u27v-fw qubes-firewall[585]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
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

runs/f2-stock-once/fw-state-plus40.txt

~~~text
--- 06:47:08.990 boot_id c1969b18-cb7b-4062-ae32-77870d958fec uptime 88.74 s
qubes-firewall: active [SubState=running Result=success NRestarts=1 ]
qubes-network:  active [SubState=exited Result=success NRestarts=0 ]
ip_forward: 1
nft tables: table ip qubes;table ip6 qubes;table inet qubes-nat-accel;table ip qubes-firewall;table ip6 qubes-firewall;
qubes-firewall forward chain: table ip qubes-firewall { chain forward { type filter hook forward priority filter; policy drop; ct state established,related accept iifname != "vif*" accept jump qubes-forward } } 
service flag /var/run/qubes-service/qubes-firewall: present
bfeab72b5b342c45d71156ba6c5566f733abfc45bb0b8c45c6e78e5005c26cee  /usr/lib/systemd/system/qubes-network.service
6f98f9ef9396bba35973ab90a2f463de97d2163c01d68263475b822b6da6a7ad  /usr/lib/systemd/system/qubes-firewall.service
3d7afd15a988d948fad924355d38c230c869ba87be7b9e93f9eba02d562188d9  /usr/lib/qubes/init/network-proxy-setup.sh
rpm -V qubes-core-agent-networking: [.......T.    /usr/lib/qubes/init/network-proxy-setup.sh .......T.    /usr/lib/systemd/system/qubes-network.service ]
Requires=system.slice sysinit.target Restart=no RestartUSec=100ms 
journal (qubes-firewall, qubes-network; last 16 lines):
Dec 14 06:46:19.198235 e2e-u27v-fw qubes-firewall[585]:     from qubesagent.firewall import main
Dec 14 06:46:19.198235 e2e-u27v-fw qubes-firewall[585]:   File "/usr/lib/python3.14/site-packages/qubesagent/firewall.py", line 32, in <module>
Dec 14 06:46:19.198235 e2e-u27v-fw qubes-firewall[585]:     import qubesdb
Dec 14 06:46:19.198235 e2e-u27v-fw qubes-firewall[585]:   File "/usr/local/lib/python3.14/site-packages/sitecustomize.py", line 30, in find_spec
Dec 14 06:46:19.198235 e2e-u27v-fw qubes-firewall[585]:     raise ModuleNotFoundError(
Dec 14 06:46:19.198235 e2e-u27v-fw qubes-firewall[585]:         "No module named 'qubesdb' (EXP-U27-ver injected start failure)", name="qubesdb")
Dec 14 06:46:19.198235 e2e-u27v-fw qubes-firewall[585]: ModuleNotFoundError: No module named 'qubesdb' (EXP-U27-ver injected start failure)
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

</details>

