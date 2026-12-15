<details><summary>Before: stock qubes-core-agent 4.3.48 (boots A and B)</summary>

```
### run stock: template fedora-44-xfce  [2026-12-12T19:41:57Z]
### A: normal boot  [2026-12-12T19:42:05Z]
qubes-core-agent-4.3.48-1.fc44.x86_64
d661fcc716688a35e9d6a06f7c43c8c5ed61030db849466e5d3e905fd65a8937  /usr/lib/qubes/init/mount-dirs.sh
[reloads requested during boot (PID 1 journal)]
[    3.347331] fedora systemd[1]: Reload requested from client PID 419 ('systemctl') (unit qubes-mount-dirs.service)...
[    3.347352] fedora systemd[1]: Reloading...
reload requests during boot: 1
[qubes-mount-dirs]
ActiveState=active Result=success ExecMainStatus=0 
[mounts]
/rw /dev/xvdb ext4
/home /dev/xvdb[/home] ext4
/usr/local /dev/xvdb[/usrlocal] ext4
[flags]
/var/run/qubes/persistent-rw-only
(end)
[failed units]
(end)
[unit count active]
132
[boot]
Startup finished in 1.091s (kernel) + 3.842s (userspace) = 4.934s 
[home works]
/home/user/l4-ok
### B: custom-persist on, only /usr/local persistent  [2026-12-12T19:42:15Z]
qubes-core-agent-4.3.48-1.fc44.x86_64
d661fcc716688a35e9d6a06f7c43c8c5ed61030db849466e5d3e905fd65a8937  /usr/lib/qubes/init/mount-dirs.sh
[reloads requested during boot (PID 1 journal)]
[    3.538574] fedora systemd[1]: Reload requested from client PID 394 ('systemctl') (unit qubes-mount-dirs.service)...
[    3.538957] fedora systemd[1]: Reloading...
reload requests during boot: 1
[qubes-mount-dirs]
ActiveState=active Result=success ExecMainStatus=0 
[mounts]
/rw /dev/xvdb ext4
/home (not a mount point)
/usr/local /dev/xvdb[/usrlocal] ext4
[flags]
custom-persist
/var/run/qubes/persistent-rw-only
(end)
[failed units]
(end)
[unit count active]
131
[boot]
Startup finished in 1.389s (kernel) + 3.884s (userspace) = 5.274s 
[home works]
/home/user/l4-ok
### end stock  [2026-12-12T19:42:18Z]
```

Full log: `logs/before-stock.txt`
</details>

<details><summary>After: qubes-core-agent 4.3.48 + #709 RPMs (boots A and B)</summary>

```
### run pr709: template e2e-l4-t709  [2026-12-12T19:42:18Z]
### A: normal boot  [2026-12-12T19:42:26Z]
qubes-core-agent-4.3.48-1.l4pr709.fc44.x86_64
93946801c9f9e9de424b77879a1fbf596740e913840fff32c486a5c9ed631927  /usr/lib/qubes/init/mount-dirs.sh
[reloads requested during boot (PID 1 journal)]
reload requests during boot: 0
[qubes-mount-dirs]
ActiveState=active Result=success ExecMainStatus=0 
[mounts]
/rw /dev/xvdb ext4
/home /dev/xvdb[/home] ext4
/usr/local /dev/xvdb[/usrlocal] ext4
[flags]
/var/run/qubes/persistent-rw-only
(end)
[failed units]
(end)
[unit count active]
132
[boot]
Startup finished in 1.159s (kernel) + 3.869s (userspace) = 5.029s 
[home works]
/home/user/l4-ok
### B: custom-persist on, only /usr/local persistent  [2026-12-12T19:42:36Z]
qubes-core-agent-4.3.48-1.l4pr709.fc44.x86_64
93946801c9f9e9de424b77879a1fbf596740e913840fff32c486a5c9ed631927  /usr/lib/qubes/init/mount-dirs.sh
[reloads requested during boot (PID 1 journal)]
reload requests during boot: 0
[qubes-mount-dirs]
ActiveState=active Result=success ExecMainStatus=0 
[mounts]
/rw /dev/xvdb ext4
/home (not a mount point)
/usr/local /dev/xvdb[/usrlocal] ext4
[flags]
custom-persist
/var/run/qubes/persistent-rw-only
(end)
[failed units]
(end)
[unit count active]
131
[boot]
Startup finished in 974ms (kernel) + 3.832s (userspace) = 4.806s 
[home works]
/home/user/l4-ok
### end pr709  [2026-12-12T19:42:39Z]
```

Full log: `logs/after-pr709.txt`
</details>

<details><summary>Unit state diff stock vs PR</summary>

```
== unit states, boot A: diff stock vs pr709 (dev-disk-by* left out)
(identical)
== unit states, boot B: diff stock vs pr709 (dev-disk-by* left out)
(identical)
```

Full log: `logs/s709-unit-diff.txt`
</details>

<details><summary>Unit tests / CI</summary>

GitLab CI for head 594b7e6f: https://gitlab.com/QubesOS/qubes-core-agent-linux/-/pipelines/3178168919 (success).
</details>
