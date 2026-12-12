Full traces of the live run (bare-metal Qubes OS 4.3.2; verbatim output of `t544.sh`):

<details><summary>Setup: AudioVM policy and qubes</summary>

```
== 2026-12-12T11:13:53Z qubes-core-admin-client#544 head 9b36a8a3d863 (backported onto release4.3 = v4.3.36 as 28a45aca)
host: dom0 Qubes release 4.3.2 (R4.3) kernel 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6
-- AudioVM policy (copied from qvm/sys-audio.sls, name replaced) -> /etc/qubes/policy.d/29-e2e-l2.policy
   admin.Events          *   e2e-l2-saud     e2e-l2-saud               allow   target=dom0
   admin.Events          *   e2e-l2-saud     @adminvm                allow   target=dom0
   admin.Events          *   e2e-l2-saud     @tag:audiovm-e2e-l2-saud  allow   target=dom0
   admin.vm.CurrentState *   e2e-l2-saud     e2e-l2-saud               allow   target=dom0
   admin.vm.CurrentState *   e2e-l2-saud     @adminvm                allow   target=dom0
   admin.vm.CurrentState *   e2e-l2-saud     @tag:audiovm-e2e-l2-saud  allow   target=dom0
   admin.vm.List         *   e2e-l2-saud     e2e-l2-saud               allow   target=dom0
   admin.vm.List         *   e2e-l2-saud     @adminvm                allow   target=dom0
   admin.vm.List         *   e2e-l2-saud     @tag:audiovm-e2e-l2-saud  allow   target=dom0
   admin.vm.property.Get               +audiovm e2e-l2-saud     @tag:audiovm-e2e-l2-saud  allow   target=dom0
   admin.vm.property.Get               +xid     e2e-l2-saud     @tag:audiovm-e2e-l2-saud  allow   target=dom0
   admin.vm.property.Get               +stubdom_xid     e2e-l2-saud     @tag:audiovm-e2e-l2-saud  allow   target=dom0
   admin.vm.property.Get               +virt_mode     e2e-l2-saud     @tag:audiovm-e2e-l2-saud  allow   target=dom0
   admin.vm.property.Get               +is_preload     e2e-l2-saud     @tag:audiovm-e2e-l2-saud  allow   target=dom0
   admin.vm.feature.CheckWithTemplate  +audio   e2e-l2-saud     @tag:audiovm-e2e-l2-saud  allow   target=dom0
   admin.vm.feature.CheckWithTemplate  +audio-model   e2e-l2-saud     @tag:audiovm-e2e-l2-saud  allow   target=dom0
pvh
audiovm  on
e2e-l2-hvm: virt_mode=hvm audiovm=e2e-l2-saud guivm=dom0 tags=audiovm-e2e-l2-saud created-by-dom0 guivm-dom0 
```

</details>

<details><summary>Before: stock python3-qubesadmin 4.3.36 in the AudioVM</summary>

```
# in the AudioVM, as user:
qvm-start-daemon --watch --all -v > /tmp/daemon-$tag.log 2>&1 &
# in dom0:
qvm-start e2e-l2-hvm; sleep 25; qvm-shutdown --wait e2e-l2-hvm
journalctl --since "$T" | grep e2e-l2-saud | grep -E 'denied|CheckWithTemplate'

######## stock python3-qubesadmin in e2e-l2-saud
python3-qubesadmin-4.3.36-1.fc44.noarch
audiovm
evolution-data-server
meminfo-writer
qubes-update-check
software-rendering
tracker
978 /usr/bin/python3 /usr/bin/qvm-start-daemon --watch --all -v
   11:14:17 qvm-start e2e-l2-hvm (HVM with stubdomain)
   in e2e-l2-saud: pacat for e2e-l2-hvm: 1027 /usr/bin/pacat-simple-vchan -l 1151 e2e-l2-hvm
   in e2e-l2-saud: qubes-guid processes: 0
   dom0 qrexec policy log for calls from e2e-l2-saud since 2026-12-12 11:14:17:
           1 dom0 qrexec-policy-daemon[219878]: qrexec: admin.vm.feature.CheckWithTemplate+audio: e2e-l2-saud -> e2e-l2-hvm: allowed to dom0
           1 dom0 qrexec-policy-daemon[219878]: qrexec: admin.vm.feature.CheckWithTemplate+audio-model: e2e-l2-saud -> e2e-l2-hvm: allowed to dom0
           1 dom0 qrexec-policy-daemon[219878]: qrexec: admin.vm.feature.CheckWithTemplate+gui: e2e-l2-saud -> e2e-l2-hvm: denied: no matching rule found
           3 dom0 qrexec-policy-daemon[219878]: qrexec: admin.vm.property.GetAll: e2e-l2-saud -> e2e-l2-hvm: denied: denied by policy /etc/qubes/policy.d/91-admin-default-deny.policy:8
   denied CheckWithTemplate+gui count: 1
   notifications shown by dom0 for denied calls: 0
   daemon log in e2e-l2-saud:
     1797074073.801333 Connection established.
     1797074073.801491 Stream already corked
     1797074073.819982 Stream successfully created.
     1797074073.819995 Buffer metrics: maxlength=4194304, tlength=3072, prebuf=2052, minreq=1024
     1797074073.820003 Using sample spec 's16le 2ch 44100Hz', channel map 'front-left,front-right'.
     1797074073.820007 Connected to device qubes-sink (35, not suspended).
     1797074098.849694 vchan_is_eof
     1797074098.850701 vchan_is_eof
     1797074098.850816 pulseaudio connection terminated
     1797074098.856229 no /audio-input-config/e2e-l2-hvm entry in QubesDB
     2026-12-12 11:14:59,871 - qvm-start-daemon - INFO - Sent SIGTERM signal to pacat-simple-vchan process 1027
     2026-12-12 11:14:59,871 [MainProcess qvm_start_daemon.cleanup_pacat_process:1067] qvm-start-daemon: Sent SIGTERM signal to pacat-simple-vchan process 1027
```

</details>

<details><summary>After: 4.3.36 + this commit (Fedora 44 RPM), with the audio regression check</summary>

```
######## PR build installed in e2e-l2-saud (non-persistent AppVM root)
qubes-core-admin-client-4.3.36-1.fc44 ########################################
python3-qubesadmin-4.3.36-1.fc44      ########################################
python3-qubesadmin-4.3.36-1.cacvm544.fc44.noarch
qubes-core-admin-client-4.3.36-1.cacvm544.fc44.noarch
python3-qubesadmin-4.3.36-1.cacvm544.fc44.noarch
audiovm
evolution-data-server
meminfo-writer
qubes-update-check
software-rendering
tracker
1153 /usr/bin/python3 /usr/bin/qvm-start-daemon --watch --all -v
   11:15:15 qvm-start e2e-l2-hvm (HVM with stubdomain)
   in e2e-l2-saud: pacat for e2e-l2-hvm: 1178 /usr/bin/pacat-simple-vchan -l 1157 e2e-l2-hvm
   in e2e-l2-saud: qubes-guid processes: 0
   dom0 qrexec policy log for calls from e2e-l2-saud since 2026-12-12 11:15:15:
           1 dom0 qrexec-policy-daemon[219878]: qrexec: admin.vm.feature.CheckWithTemplate+audio: e2e-l2-saud -> e2e-l2-hvm: allowed to dom0
           1 dom0 qrexec-policy-daemon[219878]: qrexec: admin.vm.feature.CheckWithTemplate+audio-model: e2e-l2-saud -> e2e-l2-hvm: allowed to dom0
           3 dom0 qrexec-policy-daemon[219878]: qrexec: admin.vm.property.GetAll: e2e-l2-saud -> e2e-l2-hvm: denied: denied by policy /etc/qubes/policy.d/91-admin-default-deny.policy:8
   denied CheckWithTemplate+gui count: 0
   notifications shown by dom0 for denied calls: 0
   daemon log in e2e-l2-saud:
     1797074127.055717 Connection established.
     1797074127.056464 Stream already corked
     1797074127.066823 Stream successfully created.
     1797074127.066834 Buffer metrics: maxlength=4194304, tlength=3072, prebuf=2052, minreq=1024
     1797074127.066842 Using sample spec 's16le 2ch 44100Hz', channel map 'front-left,front-right'.
     1797074127.066845 Connected to device qubes-sink (35, not suspended).
     1797074152.088401 vchan_is_eof
     1797074152.088963 vchan_is_eof
     1797074152.089064 pulseaudio connection terminated
     1797074152.091208 no /audio-input-config/e2e-l2-hvm entry in QubesDB
     2026-12-12 11:15:52,928 - qvm-start-daemon - INFO - Sent SIGTERM signal to pacat-simple-vchan process 1178
     2026-12-12 11:15:52,928 [MainProcess qvm_start_daemon.cleanup_pacat_process:1067] qvm-start-daemon: Sent SIGTERM signal to pacat-simple-vchan process 1178
policy file removed: ls: cannot access '/etc/qubes/policy.d/29-e2e-l2.policy': No such file or directory
e2e-l2-saud shut down (its root changes are discarded)
lock released 11:16:05
  timeout:  300    cycle:  300
  Standby: 600    Suspend: 0    Off: 900
  DPMS is Enabled
DONE
```

</details>
