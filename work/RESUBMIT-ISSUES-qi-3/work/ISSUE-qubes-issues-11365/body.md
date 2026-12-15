### Qubes OS release

Qubes OS 4.3.2 (`qubes-core-dom0` 4.3.53-1)

### Brief summary

The net qube holds only one set of firewall rules for two running qubes that have the same manually set IP. The rules written last replace the others there, while `qvm-firewall` still lists the rules of each qube. A clone keeps the manually set IP of its original, so this happens when a qube and its clone run at the same time.

### Steps to reproduce

In dom0, with `sys-firewall` as the default net qube and 10.137.0.233 unused:

1. Create a qube with a manually set IP and a single `drop` rule. Start it, and read the rule that the net qube holds for the address:

   ```sh
   qvm-create --class AppVM --template fedora-44-xfce --label red ip-orig
   qvm-prefs ip-orig ip 10.137.0.233
   qvm-firewall ip-orig add action=drop
   qvm-firewall ip-orig del --rule-no 0
   qvm-start ip-orig
   qubesdb-read -d sys-firewall /qubes-firewall/10.137.0.233/0000
   ```

2. Clone it, reset the clone to the default `accept` rule, and start it:

   ```sh
   qvm-clone ip-orig ip-clone
   qvm-firewall ip-clone reset
   qvm-start ip-clone
   ```

3. Read the rule again, and list the rules of the first qube:

   ```sh
   qubesdb-read -d sys-firewall /qubes-firewall/10.137.0.233/0000
   qvm-firewall ip-orig list
   ```

### Expected behavior

Starting the clone should fail while the original runs with the same address behind the same net qube, and the net qube should keep the `action=drop` rule. The clone should start once the original stops ([marmarek](https://github.com/QubesOS/qubes-issues/issues/11365#issuecomment-7620971537), [unman](https://github.com/QubesOS/qubes-issues/issues/11365#issuecomment-7621255343)).

### Actual behavior

Both qubes run. The first read prints `action=drop`. After the clone starts, the second read prints `action=accept`, and `qvm-firewall` still lists the drop rule for the first qube:

```text
$ qubesdb-read -d sys-firewall /qubes-firewall/10.137.0.233/0000
action=accept
$ qvm-firewall ip-orig list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
```

### Additional information

qubesd stores firewall rules in the QubesDB of the net qube by IP address ([code at v4.3.53](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/vm/mix/net.py#L506-L525)). Starting the second qube replaces the rules at that address.

The user sets both addresses in dom0. In a separate test without the fix, three pings from the first qube left the net qube while both qubes ran (QubesOS/qubes-core-admin#1011).

Workaround: give the clone its own address before starting it. `qvm-prefs --default ip-clone ip` returned it to an automatic address in my test.

Proposed fix: QubesOS/qubes-core-admin#1011, which refuses the second start.

[Test record](PROOF_URL). The fold is its run log. The five settings after `qvm-create` are specific to my virtual test machine. The last command counts the qubes left over: it prints 0, and `grep -c` then exits with status 1.

<details><summary>Run log: Qubes OS 4.3.2, qubes-core-dom0 4.3.53-1, a qube and its clone with one manually set IP</summary>

```text
# 2026-12-14T20:24:09Z boot_id bc0c5942-3438-4f30-a797-90a308f0e0b7
$ cat /etc/qubes-release
Qubes release 4.3.2 (R4.3)
$ rpm -q qubes-core-dom0 qubes-core-admin-client
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
$ qvm-run -q -p sys-firewall 'rpm -q qubes-core-agent-networking'
qubes-core-agent-networking-4.3.48-1.fc44.noarch

$ qvm-create --class AppVM --template fedora-44-xfce --label red ip-orig
# settings this virtual test machine needs to start qubes (not part of the steps)
$ qvm-prefs ip-orig guivm ''
$ qvm-prefs ip-orig memory 600
$ qvm-prefs ip-orig maxmem 1000
$ qvm-prefs ip-orig qrexec_timeout 1200
$ qvm-prefs ip-orig kernelopts 'swiotlb=2048 xen_scrub_pages=0'

$ qvm-prefs ip-orig netvm
sys-firewall
$ qvm-prefs ip-orig ip 10.137.0.233
$ qvm-firewall ip-orig add action=drop
$ qvm-firewall ip-orig del --rule-no 0
$ qvm-firewall ip-orig list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
$ qvm-start ip-orig
$ qubesdb-read -d sys-firewall /qubes-firewall/10.137.0.233/0000
action=drop

$ qvm-clone ip-orig ip-clone
ip-clone: Cloning private volume
$ qvm-prefs ip-clone ip
10.137.0.233
$ qvm-firewall ip-clone reset
$ qvm-firewall ip-clone list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
$ qvm-start ip-clone
$ qvm-ls --fields NAME,STATE,NETVM,IP ip-orig ip-clone
please wait... ..........
NAME      STATE    NETVM         IP
ip-clone  Running  sys-firewall  10.137.0.233
ip-orig   Running  sys-firewall  10.137.0.233
$ qubesdb-read -d sys-firewall /qubes-firewall/10.137.0.233/0000
action=accept
$ qvm-firewall ip-orig list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -

# Clean-up
$ qvm-shutdown -q --wait --timeout 120 ip-clone ip-orig
$ qvm-remove -q -f ip-clone ip-orig
$ qvm-ls --raw-list | grep -c '^ip-'
0
[rc=1]
# 2026-12-14T20:25:28Z end
```

</details>

Models used: finding by unknown, verification by Claude Opus 5.5, Gemini 4 Carbon and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, title by Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
