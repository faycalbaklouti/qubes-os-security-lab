# Council RESUBMIT-V3-dist-upgrade-PR26-body, round 1 (prose, QubesOS/qubes-dist-upgrade), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.round1.md: openai/gpt-6.3-astra | 17 cuts applied, 0 not found | - | - | 49 s |
| reader body.round1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.round1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-dist-upgrade-PR26-body/round-1/cut-body.round1.md` (17 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A compromised qube that runs during stage 5 (`--finalize`) of the upgrade to R4.3 can get its own writable volume added to the LVM devices file in dom0." WITH "During stage 5 (`--finalize`) of the upgrade to R4.3, a running compromised qube can get its own writable volume added to dom0's LVM devices file."
- REPLACE "LVM in dom0 then reads the volume group metadata the qube writes there on every later scan, also after reboots." WITH "LVM in dom0 then reads the qube's volume group metadata on every subsequent scan, even after reboots."
- REPLACE "I upgraded R4.2.4 to R4.3.2 with the official 4.2.5-1 and observed that stage 5 added the volatile volumes of sys-net and of a qube on a file pool." WITH "In the official upgrade, stage 5 added the volatile volumes of sys-net and a qube on a file pool."
- REPLACE "When sys-net then wrote a volume group named `qubes_dom0`, starting a qube and creating a qube failed in 3 of 3 attempts." WITH "When sys-net wrote a volume group named `qubes_dom0`, starting and creating qubes failed in all three attempts."
- REPLACE "The qubes that can do this are the ones stage 5 keeps running:" WITH "Stage 5 keeps these qubes running:"
- REPLACE "The system also needs one of the two setups that [QSB-078](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt) names:" WITH "This requires one of the two [QSB-078](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt) setups:"
- REPLACE "In stage 5, `vgimportdevices --all` adds the PVs of every complete volume group that dom0 can see at that moment. That includes the groups that running qubes wrote on their own volumes." WITH "In stage 5, `vgimportdevices --all` adds the PVs of every complete volume group visible to dom0, including those running qubes wrote on their own volumes."
- REPLACE "Stage 5 now passes the ten rules of the R4.2 default filter to `vgs` and `vgimportdevices --all`, so the import accepts what R4.2 accepted. The rules are copied in the same order from the [R4.2 lvm2 patch](https://github.com/QubesOS/qubes-lvm2/blob/release4.2/lvm2-set-default-global_filter.patch)." WITH "Stage 5 now passes the ten default filter rules from the [R4.2 lvm2 patch](https://github.com/QubesOS/qubes-lvm2/blob/release4.2/lvm2-set-default-global_filter.patch) to `vgs` and `vgimportdevices --all` in their original order, so the import accepts what R4.2 accepted."
- REPLACE "QSB-078 told users with customized storage to set their own filter, and forcing the default on them would drop devices that their filter accepts." WITH "QSB-078 advised custom filters for customized storage. Forcing the default would drop devices those filters accept."
- REPLACE "I didn't limit the import to the root volume group or the Qubes pools, because then a second volume group, such as a pool on a second disk, would drop out of LVM." WITH "Limiting the import to the root volume group or the Qubes pools would drop a second volume group from LVM."
- REPLACE "One other behaviour changes: a repeat `--finalize` over a devices file that exists but is empty now imports the PVs the filter accepts, where `main` leaves the file empty." WITH "Repeating `--finalize` with an existing empty devices file now imports the PVs the filter accepts. `main` leaves the file empty."
- REPLACE "Systems that the official package already upgraded keep their entries, also when `--finalize` runs again, because the import only adds entries." WITH "On systems already upgraded by the official package, rerunning `--finalize` keeps existing entries because the import only adds entries."
- REPLACE "Between the package swap in stage 3 and stage 5, dom0 has neither the R4.2 filter nor a devices file, with or without this change. During that time LVM in dom0 reads the qubes' volume groups." WITH "Between the stage 3 package swap and stage 5, dom0 still has neither the R4.2 filter nor a devices file, so LVM reads the qubes' volume groups."
- REPLACE "Should stage 3 create the devices file as well, or would you rather have that as a separate change?" WITH "Should stage 3 also create the devices file, or should that be a separate change?"
- REPLACE "On it, sys-net and a qube `work` on a file pool write a volume group to their volatile volumes at every boot." WITH "At every boot, sys-net and `work` (on a file pool) each write a volume group to their volatile volume."
- REPLACE "The unattended upgrade finished and normal use passed: qubes could be created, started, resized, cloned, backed up and removed, and a disposable started." WITH "The unattended upgrade finished. I created, started, resized, cloned, backed up and removed qubes, and started a disposable."
- REPLACE "A second LUKS volume group was imported too, and a Btrfs install also passed." WITH "The import included a second LUKS volume group. A Btrfs install also passed."

### Reader

1. The R4.3 upgrade can undo the protection against QSB-078 by adding a running qube's writable volume to dom0's LVM devices file. The change restores the R4.2 filtering rules during the import while respecting custom storage configurations.

2. On systems with ephemeral volatile volumes or both LVM and non-LVM pools, a compromised qube left running during stage 5 can make dom0 read its volume group metadata on subsequent scans, even after reboot. A conflicting `qubes_dom0` volume group prevented users from starting or creating qubes. Default installations are unaffected.

3. Stage 5 applies the R4.2 default filter to `vgs` and `vgimportdevices --all` unless the administrator configured a filter. It also handles an existing empty devices file when rerunning `--finalize`. It doesn't remove entries already imported.

4. Reusing the old rules preserves the storage configurations R4.2 accepted. Overriding custom filters or importing only known Qubes volume groups could make legitimate storage unavailable.

5. I'd want to know what triggers LVM scans between stages 3 and 5 and whether the same failure can interrupt the upgrade before the fix runs. I'd also check that custom filters, additional legitimate volume groups and reruns with an empty devices file were tested. How will users who already upgraded find the cleanup instructions?

6. I would have skimmed:
   - “In the official upgrade, stage 5 added the volatile volumes of sys-net and a qube on a file pool.”
   - “QSB-078 advised custom filters for customized storage.”
   - “Written with AI assistance: AI models found the bug, wrote the patch and this text, and tested it in real upgrades from R4.2.4 to R4.3.2 in virtual machines, with nothing checked by hand.”

7. Yes. I want to see whether the patched upgrade excluded the qubes' volumes in both affected configurations while retaining legitimate storage, and whether the tests covered the interval between stages 3 and 5.
