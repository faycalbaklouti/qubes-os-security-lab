Full traces of the live run (bare-metal Qubes OS 4.3.2 dom0; verbatim output of `t250.sh`):

<details><summary>Setup and before: base a2ff2c3 vmupdate</summary>

```
VU(){ PYTHONPATH=/var/tmp/l2e/vmupd-$1/usr/lib/python3.13/site-packages timeout 300 python3 -c "import sys; sys.argv[0]='qubes-vm-update'; from vmupdate.vmupdate import main; sys.exit(main())" "${@:2}"; }
VU cala2ff --targets e2e-l2-upd,e2e-l2-upd2 --force-update --just-print-progress
VU cala2ff --targets e2e-l2-upd,e2e-l2-upd2 --force-update

== 2026-12-12T09:49:34Z qubes-core-admin-linux#250 head c8d37420d5a8
host: dom0 Qubes release 4.3.2 (R4.3) kernel 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
python3-qubesadmin-4.3.36-1.fc41.noarch
cala2ff RPM: qubes-core-dom0-linux-4.4.1-1.cala2ff.fc41.x86_64.rpm vmupdate files sha: 5d3260db81a98a2e
cal250 RPM: qubes-core-dom0-linux-4.4.1-1.cal250.fc41.x86_64.rpm vmupdate files sha: fb406857614f2be9
-- lab hook in throwaway templates (stands in for a compromised template's update agent output):
   e2e-l2-upd /etc/l2e-progress: nan|   |250|-3|20.0|inf|40.0|100.0|<EOF>|
   e2e-l2-upd2 /etc/l2e-progress: 25.0|50.0|75.0|100.0|<EOF>|

######## cala2ff: qubes-vm-update --targets e2e-l2-upd,e2e-l2-upd2 --force-update --just-print-progress (what the updater GUI reads)
exit code 26
   24 lines; unique lines:
           2 e2e-l2-upd2 pending None
           1 e2e-l2-upd2 updating 0.0
           3 e2e-l2-upd2 updating 100.0
           2 e2e-l2-upd2 updating 25.0
           2 e2e-l2-upd2 updating 50.0
           2 e2e-l2-upd2 updating 75.0
           2 e2e-l2-upd done error
           1 e2e-l2-upd updating 0.0
           9 e2e-l2-upd updating nan
-- cala2ff: terminal bars (qubes-vm-update --targets ... --force-update, stdout+stderr captured)
exit code 1
   62 lines, 4247 bytes; last lines:
         return self.format_meter(**self.format_dict)
       File "/usr/lib/python3.13/site-packages/tqdm/std.py", line 574, in format_meter
         remaining_str = tqdm.format_interval(remaining) if rate else '?'
       File "/usr/lib/python3.13/site-packages/tqdm/std.py", line 415, in format_interval
         mins, s = divmod(int(t), 60)
     ValueError: cannot convert float NaN to integer
```

</details>

<details><summary>After: this branch (c8d37420) vmupdate</summary>

```
######## cal250: qubes-vm-update --targets e2e-l2-upd,e2e-l2-upd2 --force-update --just-print-progress (what the updater GUI reads)
exit code 0
   11 lines; unique lines:
           1 e2e-l2-upd2 done no_updates
           1 e2e-l2-upd2 updating 0.0
           1 e2e-l2-upd2 updating 100.0
           1 e2e-l2-upd2 updating 25.0
           1 e2e-l2-upd2 updating 50.0
           1 e2e-l2-upd2 updating 75.0
           1 e2e-l2-upd done no_updates
           1 e2e-l2-upd updating 0.0
           1 e2e-l2-upd updating 100.0
           1 e2e-l2-upd updating 20.0
           1 e2e-l2-upd updating 40.0
-- cal250: terminal bars (qubes-vm-update --targets ... --force-update, stdout+stderr captured)
exit code 0
   12 lines, 1709 bytes; last lines:
     
e2e-l2-upd2 (updating):  50%|█████     | 50.0/100 [00:12<00:10,  4.93it/s]
     
e2e-l2-upd2 (updating):  75%|███████▌  | 75.0/100 [00:12<00:02,  8.50it/s]
     
e2e-l2-upd2 (updating):  75%|███████▌  | 75.0/100 [00:12<00:02,  8.50it/s]
     
e2e-l2-upd2 (updating): 100%|██████████| 100.0/100 [00:12<00:00, 12.91it/s]
     
e2e-l2-upd2 (no updates): 100%|██████████| 100.0/100 [00:13<00:00, 12.91it/s]
e2e-l2-upd (no updates): 100%|██████████| 100.0/100 [00:13<00:00,  7.27it/s]
     
e2e-l2-upd2 (no updates): 100%|██████████| 100.0/100 [00:13<00:00,  7.27it/s]
```

</details>

<details><summary>Regression: both templates print normal progress</summary>

```
######## regression: normal progress only (both templates print 25/50/75/100)
exit code 0
         1 e2e-l2-upd2 done no_updates
         1 e2e-l2-upd2 updating 0.0
         1 e2e-l2-upd2 updating 100.0
         1 e2e-l2-upd2 updating 25.0
         1 e2e-l2-upd2 updating 50.0
         1 e2e-l2-upd2 updating 75.0
         1 e2e-l2-upd done no_updates
         1 e2e-l2-upd updating 0.0
         1 e2e-l2-upd updating 100.0
         1 e2e-l2-upd updating 25.0
         1 e2e-l2-upd updating 50.0
         1 e2e-l2-upd updating 75.0
DONE
```

</details>
