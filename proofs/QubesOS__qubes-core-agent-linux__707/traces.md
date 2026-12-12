Full trace of the live run (bare-metal Qubes OS 4.3.2; verbatim output of `t707c.sh`):

<details><summary>Setup: install each DEB in its template clone</summary>

```
# per build: qvm-clone debian-13-xfce <tpl>; dpkg -i qubes-core-agent_4.3.48-1_amd64.deb in it; AppVM on it
# per check: qvm-start <appvm>; sleep 25; pgrep -af system-config-printer/applet.py; grep VmRSS /proc/<pid>/status

== 2026-12-12T11:29:19Z qubes-core-agent-linux#707 head 584cd3007b7d (cherry-picked onto release4.3 as ca9f081c), base release4.3 e1cf5585
host: dom0 Qubes release 4.3.2 (R4.3) kernel 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6
Processing triggers for man-db (2.13.1-1) ...
qubes-core-agent 4.3.48-1
system-config-printer 1.5.18-4
20e3ec91dad6540510eec4b85c8e60de21c9cd39e4a92b0fe40460843807c08c  qubes-core-agent_4.3.48-1_amd64.deb
ls: cannot access '/etc/qubes/autostart/print-applet.desktop.d/': No such file or directory
Processing triggers for man-db (2.13.1-1) ...
qubes-core-agent 4.3.48-1
system-config-printer 1.5.18-4
6de8258d78af64ce5ecbcc45b5ebbae39bbcb5bc49a383095ff19282e2ec8e0e  qubes-core-agent_4.3.48-1_amd64.deb
30_qubes.conf
```

</details>

<details><summary>Before: release4.3, cups off</summary>

```
######## base (release4.3 DEB), cups service off
   [base-cupsoff] cups service: unset; /run/qubes-service/cups: ls: cannot access '/run/qubes-service/cups': No such file or directory
   [base-cupsoff] drop-in: cat: /etc/qubes/autostart/print-applet.desktop.d/30_qubes.conf: No such file or directory 
   [base-cupsoff] applet processes: 912 /usr/bin/python3 /usr/share/system-config-printer/applet.py
   [base-cupsoff] applet RSS: VmRSS:	   39324 kB
/root/e2e/L2/shots/707/707c-base-cupsoff.png (1024, 768) colours 3762 black% 0.6
```

</details>

<details><summary>After: release4.3 + this commit, cups off</summary>

```
######## PR (release4.3 + PR DEB), cups service off
   [pr-cupsoff] cups service: unset; /run/qubes-service/cups: ls: cannot access '/run/qubes-service/cups': No such file or directory
   [pr-cupsoff] drop-in: [Desktop Entry] AutostartCondition=if-exists /run/qubes-service/cups 
   [pr-cupsoff] applet processes: 
   [pr-cupsoff] applet RSS: 
/root/e2e/L2/shots/707/707c-pr-cupsoff.png (1024, 768) colours 2106 black% 0.0
```

</details>

<details><summary>Regression: this commit, cups on</summary>

```
######## regression: PR, cups service on
   [pr-cupson] cups service: on; /run/qubes-service/cups: /run/qubes-service/cups
   [pr-cupson] drop-in: [Desktop Entry] AutostartCondition=if-exists /run/qubes-service/cups 
   [pr-cupson] applet processes: 907 /usr/bin/python3 /usr/share/system-config-printer/applet.py
   [pr-cupson] applet RSS: VmRSS:	   39564 kB
/root/e2e/L2/shots/707/707c-pr-cupson.png (1024, 768) colours 1868 black% 0.0
```

</details>
