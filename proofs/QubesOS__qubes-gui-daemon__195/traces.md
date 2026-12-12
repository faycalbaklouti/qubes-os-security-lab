Full traces of the live run (bare-metal Qubes OS 4.3.2; verbatim output):

<details><summary>dom0: install of the selinux subpackage, official 4.3.20, main and this branch</summary>

```
######## (A) dom0: install qubes-gui-daemon-selinux (dom0 SELinux state: Disabled; selinux-policy: selinux-policy-targeted-41.47-1.fc41.noarch)
-- stock: rpm -Uvh --oldpackage --replacepkgs qubes-gui-daemon-selinux-4.3.20-1.fc41.x86_64.rpm
   Verifying...                          ########################################
   Preparing...                          ########################################
   Updating / installing...
   qubes-gui-daemon-selinux-4.3.20-1.fc41########################################
   Failed to resolve typeattributeset statement at /var/lib/selinux/targeted/tmp/modules/200/qubes-gui-daemon/cil:5
   Failed to resolve AST
   semodule:  Failed!
   Cleaning up / removing...
   qubes-gui-daemon-selinux-4.3.20-1.fc41########################################
   module in the targeted store: 0 (semodule -l | grep qubes-gui-daemon)
-- gdmain: rpm -Uvh --oldpackage --replacepkgs qubes-gui-daemon-selinux-4.4.0-1.gdmain.fc41.x86_64.rpm
   Verifying...                          ########################################
   Preparing...                          ########################################
   Updating / installing...
   qubes-gui-daemon-selinux-4.4.0-1.gdmai########################################
   Failed to resolve typeattributeset statement at /var/lib/selinux/targeted/tmp/modules/200/qubes-gui-daemon/cil:5
   Failed to resolve AST
   semodule:  Failed!
   Cleaning up / removing...
   qubes-gui-daemon-selinux-4.3.20-1.fc41########################################
   module in the targeted store: 0 (semodule -l | grep qubes-gui-daemon)
-- gd195: rpm -Uvh --oldpackage --replacepkgs qubes-gui-daemon-selinux-4.4.0-1.gd195.fc41.x86_64.rpm
   Verifying...                          ########################################
   Preparing...                          ########################################
   Updating / installing...
   qubes-gui-daemon-selinux-4.4.0-1.gd195########################################
   Cleaning up / removing...
   qubes-gui-daemon-selinux-4.4.0-1.gdmai########################################
   module in the targeted store: 1 (semodule -l | grep qubes-gui-daemon)
-- restore stock selinux subpackage
OK   qubes-gui-daemon-selinux-4.3.20-1.fc41.x86_64
   rpm -V clean
```

</details>

<details><summary>Enforcing Fedora 44 qube: main vs this branch module, Xorg in xserver_t</summary>

```
== 2026-12-12T11:48:51Z qubes-gui-daemon#195 head 987b810bc7aa, part B: X server in xserver_t creates /run/qubes/shm.id.4
host: dom0 Qubes release 4.3.2 (R4.3) kernel 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6
setools-console-4.6.0-6.fc44          ########################################
xorg-x11-drv-dummy-0.4.1-8.fc44       ########################################
libconfig-1.8.2-2.fc44                ########################################
qubes-gui-daemon-4.4.0-1.gdvmmain.fc44########################################
Enforcing
selinux-policy-targeted-44.13-1.fc44.noarch
qubes-core-agent-selinux-4.3.48-1.fc44.noarch
xorg-x11-server-Xorg-21.1.26-1.fc44.x86_64
xorg-x11-drv-dummy-0.4.1-8.fc44.x86_64
qubes-gui-daemon-4.4.0-1.gdvmmain.fc44.x86_64
-- no qubes-gui-daemon module
   [no module] X server :4 pid 1036 context: unconfined_u:unconfined_r:xserver_t:s0-s0:c0.c1023
   [no module] /run/qubes/shm.id.4: unconfined_u:object_r:qubes_var_run_t:s0 /run/qubes/shm.id.4
   [no module] AVC denials since 11:49:05: 0 
   [no module] X log: shmoverride constructor running shmoverride: running with shm file /var/run/qubes/shm.id.4 	(WW) warning, (EE) error, (NI) not implemented, (??) unknown. 
-- qubes-gui-daemon-selinux from gdvmmain
   module loaded: 1
   [gdvmmain] X server :4 pid 1218 context: unconfined_u:unconfined_r:xserver_t:s0-s0:c0.c1023
   [gdvmmain] /run/qubes/shm.id.4: unconfined_u:object_r:qubes_var_run_t:s0 /run/qubes/shm.id.4
   [gdvmmain] AVC denials since 11:49:31: 0 
   [gdvmmain] X log: shmoverride constructor running shmoverride: running with shm file /var/run/qubes/shm.id.4 	(WW) warning, (EE) error, (NI) not implemented, (??) unknown. 
-- qubes-gui-daemon-selinux from gdvm195
   module loaded: 1
   [gdvm195] X server :4 pid 1368 context: unconfined_u:unconfined_r:xserver_t:s0-s0:c0.c1023
   [gdvm195] /run/qubes/shm.id.4: unconfined_u:object_r:qubes_var_run_t:s0 /run/qubes/shm.id.4
   [gdvm195] AVC denials since 11:49:54: 0 
   [gdvm195] X log: shmoverride constructor running shmoverride: running with shm file /var/run/qubes/shm.id.4 	(WW) warning, (EE) error, (NI) not implemented, (??) unknown. 
shut down after the test: e2e-l2-sel
```

</details>
