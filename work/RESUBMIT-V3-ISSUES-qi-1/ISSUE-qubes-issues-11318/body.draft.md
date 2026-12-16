### Qubes OS release

R4.3 (qubes-core-dom0 4.3.53-1 from current, 4.3.55-1 from current-testing)

### Brief summary

Software in a compromised disposable can get around the firewall rules the user set on its disposable template. Those rules are enforced by the firewall qube, but the disposable keeps its copy of them only in memory. After qubesd restarts, the disposable falls back to the default accept rule and nothing warns the user. qubesd restarts on every reboot and on every qubes-core-dom0 update. Restoring a backup of a named disposable also loses the rules. I tested this on Qubes OS 4.3.2 with the signed 4.3.55-1. The template of a named disposable had a single drop rule. After a qubesd restart, the disposable listed accept, and 3 of 3 pings to the upstream qube got out.

### Steps to reproduce

In dom0 (work-dvm and work-disp are new qubes, and any template works):

```
qvm-create --class AppVM --template fedora-44-xfce --label red --prop template_for_dispvms=True work-dvm
qvm-firewall work-dvm add action=drop
qvm-firewall work-dvm del --rule-no 0
qvm-create --class DispVM --template work-dvm --label red work-disp
qvm-firewall work-disp list                 # drop
ls /var/lib/qubes/appvms/work-disp/         # no firewall.xml
sudo systemctl restart qubesd
qvm-firewall work-disp list                 # accept
```

### Expected behavior

After the restart, work-disp still lists the drop rule it got from work-dvm.

### Actual behavior

After the restart, work-disp lists the default accept rule, and once it starts the firewall qube enforces accept.

### Additional information

The disposable copies the template's rules but never saves them to firewall.xml: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/dispvm.py#L441

QubesOS/qubes-core-admin#1000 fixes this by saving the copied rules when the disposable is created.

Workaround: set the rules on the disposable itself with `qvm-firewall`, which saves firewall.xml. Disposables created before the fix still have the problem, so set their rules again as well.

I tested on a nested Qubes OS 4.3.2 system, not on real hardware. I did not test the traffic of a disposable that keeps running across the restart, and I did not test other releases. The live runs and logs are on the proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a18ea57333890d8027991ad04661aba2d8d53831/proofs/QubesOS__qubes-core-admin__1000-r2/README.md

<details><summary>Signed 4.3.55-1 vs. the fix commit</summary>

| | signed 4.3.55-1 | with the commit |
|---|---|---|
| `qvm-firewall <disposable> list` after a qubesd restart | accept | drop |
| firewall qube QubesDB for the named disposable once it starts | `0000 = action=accept` | `0000 = action=drop` |
| ping from the named disposable to the upstream qube, 3 sent | 3 received | 0 received |

</details>

Written with AI assistance: the AI found the bug, ran the live tests and wrote this text. No person re-ran the steps by hand.
