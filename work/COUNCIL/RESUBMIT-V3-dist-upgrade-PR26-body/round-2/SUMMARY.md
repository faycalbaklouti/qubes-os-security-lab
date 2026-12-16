# Council RESUBMIT-V3-dist-upgrade-PR26-body, round 2 (prose, QubesOS/qubes-dist-upgrade), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.after-round1.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 43 s |
| reader body.after-round1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.after-round1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-dist-upgrade-PR26-body/round-2/cut-body.after-round1.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "During stage 5 (`--finalize`) of the upgrade to R4.3, a running compromised qube can get its own writable volume added to dom0's LVM devices file." WITH "A compromised qube can get its own writable volume added to dom0's LVM devices file if it runs during stage 5 of the R4.3 upgrade."
- REPLACE "Stage 5 keeps these qubes running: sys-net, sys-firewall, sys-usb and any qube named with `--keep-running`." WITH "Stage 5 keeps sys-net, sys-firewall, sys-usb and any qube named with `--keep-running` running."
- REPLACE "R4.2 hides these volumes from LVM with the default `global_filter` of its lvm2 package, which was the fix for QSB-078." WITH "R4.2 hides these volumes with its lvm2 package's default `global_filter`, the fix for QSB-078."
- REPLACE "A `global_filter` set in `lvm.conf` still wins. Forcing the default would drop devices those filters accept." WITH "A `global_filter` in `lvm.conf` takes precedence because the default could exclude devices it accepts."
- REPLACE "Repeating `--finalize` with an existing empty devices file now imports the PVs the filter accepts. `main` leaves the file empty." WITH "On a repeat `--finalize`, an empty devices file now gets the PVs the filter accepts; `main` leaves it empty."
- REPLACE "On systems already upgraded by the official package, rerunning `--finalize` keeps existing entries because the import only adds entries. The proof page shows how to list and remove them." WITH "After an official upgrade, rerunning `--finalize` only adds entries; the proof page shows how to list and remove existing ones."
- REPLACE "I upgraded R4.2.4 to R4.3.2 in place on a test system with both QSB-078 setups. At every boot, sys-net and `work` (on a file pool) each write a volume group to their volatile volume." WITH "I tested the in-place R4.2.4 to R4.3.2 upgrade with both QSB-078 setups: sys-net and `work` (on a file pool) each wrote a volume group to their volatile volume at every boot."
- REPLACE "From the same saved disk, I ran stages 4 to 6 once with the official 4.2.5-1 and once with this commit built as an RPM." WITH "I ran stages 4 to 6 from the same saved disk with official 4.2.5-1 and again with this commit built as an RPM."
- REPLACE "With the official package, stage 5 added 3 devices, and the `qubes_dom0` write made starting and creating qubes fail in 3 of 3 attempts. With this change, stage 5 added only dom0's LUKS PV, and all 3 attempts succeeded." WITH "Stage 5 added 3 devices before and only dom0's LUKS PV after; the `qubes_dom0` write broke starting and creating qubes in all 3 attempts before and none after."
- REPLACE "The unattended upgrade finished. I created, started, resized, cloned, backed up and removed qubes, and started a disposable. The import included a second LUKS volume group. A Btrfs install also passed." WITH "The unattended upgrade finished, and checks passed for qube creation, startup, resizing, cloning, backup and removal, disposable startup, importing a second LUKS volume group and a Btrfs install."

### Reader

1. The R4.3 upgrade can permanently expose dom0’s LVM scans to metadata controlled by a running qube. The patch restores the R4.2 device filtering rules when stage 5 builds the LVM devices file.

2. Users with ephemeral volatile volumes or both LVM and non-LVM pools are affected. A compromised qube running during stage 5 can cause dom0 to import its volume into the devices file. A conflicting volume group name can then prevent users from starting or creating qubes, even after reboot. Default installations are unaffected.

3. Stage 5 applies the ten R4.2 filter rules to both `vgs` and `vgimportdevices --all`, respecting an explicit `global_filter` in `lvm.conf`. It also populates an empty devices file on a repeat `--finalize`. It does not remove entries already imported.

4. Reusing the old filter preserves the devices R4.2 accepted. Restricting imports to the root volume group or Qubes pools could exclude legitimate additional volume groups. Respecting an explicit filter preserves the administrator’s configuration.

5. I’d check whether the exposure between stages 3 and 5 warrants fixing in the same PR. I’d also check both affected storage configurations, a default installation, an explicit filter, a second legitimate volume group and repeated `--finalize` runs. I’d want to see what recovery entails for users who already upgraded.

6. I would have skimmed these two sentences:

   > I upgraded R4.2.4 to R4.3.2 with the official 4.2.5-1 and observed that stage 5 added the volatile volumes of sys-net and of a qube on a file pool.

   > Written with AI assistance: AI models found the bug, wrote the patch and this text, and tested it in real upgrades from R4.2.4 to R4.3.2 in virtual machines, with nothing checked by hand.

7. Yes. I’d want to see that the patched upgrade excludes the qube-controlled volumes while retaining legitimate ones, and that creating and starting qubes works afterward. The visible text gives me the failure evidence but leaves the patched results in the fold.
