Full traces of the live run (bare-metal Qubes OS 4.3.2 dom0; verbatim output of `t363b.sh`):

<details><summary>Before: official 4.3.26 RPM</summary>

```
# template e2e-l2-upd reports on its update agent's stderr: 10.0 inf 50.0 100.0 ; e2e-l2-upd2: 25.0 50.0 75.0 100.0
qubes-update-gui --targets e2e-l2-upd,e2e-l2-upd2 --force-update   # as the desktop user on :0, screenshot after 45 s

######## stock
OK   qubes-desktop-linux-manager-4.3.26-1.fc41.noarch
   updater window 79691783: Qubes OS Update
/root/e2e/L2/shots/363/363-stock-progress.png (1024, 768) colours 1985 black% 0.4
   updater still running: yes
   log: Exception in thread Thread-2 (read_stderrs):
   log: Traceback (most recent call last):
   log:     progress = int(float(info))
   log: OverflowError: cannot convert float infinity to integer
```

</details>

<details><summary>After: 4.3.26 + this commit, and restore</summary>

```
######## bpdlm363
OK   qubes-desktop-linux-manager-4.3.26-1.bpdlm363.fc41.noarch
   updater window 79691783: Qubes OS Update
/root/e2e/L2/shots/363/363-bpdlm363-progress.png (1024, 768) colours 1939 black% 0.4
   updater still running: yes
OK   qubes-desktop-linux-manager-4.3.26-1.fc41.noarch
rpm -V clean
```

</details>
