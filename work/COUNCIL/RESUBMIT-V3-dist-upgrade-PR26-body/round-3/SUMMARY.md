# Council RESUBMIT-V3-dist-upgrade-PR26-body, round 3 (prose, QubesOS/qubes-dist-upgrade), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.after-round2.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 41 s |
| reader body.after-round2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.after-round2.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-dist-upgrade-PR26-body/round-3/cut-body.after-round2.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A compromised qube can get its own writable volume added to dom0's LVM devices file if it runs during stage 5 of the R4.3 upgrade." WITH "A compromised qube can get its writable volume into dom0's LVM devices file if it runs during stage 5 of the R4.3 upgrade."
- REPLACE "on every subsequent scan, even after reboots" WITH "on every later scan, even after reboots"
- REPLACE "Stage 5 keeps sys-net, sys-firewall, sys-usb and any qube named with `--keep-running` running." WITH "Stage 5 keeps sys-net, sys-firewall and sys-usb running, plus any qube named with `--keep-running`."
- REPLACE "This requires one of the two [QSB-078](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt) setups:" WITH "This requires either [QSB-078](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt) setup:"
- REPLACE "R4.2 hides these volumes with its lvm2 package's default `global_filter`, the fix for QSB-078." WITH "R4.2 hides these volumes with the default `global_filter` added to lvm2 for QSB-078."
- DELETE ", so the import accepts what R4.2 accepted"
- REPLACE "A `global_filter` in `lvm.conf` takes precedence because the default could exclude devices it accepts." WITH "A `global_filter` in `lvm.conf` wins because the default could exclude devices it allows."
- REPLACE "Limiting the import to the root volume group or the Qubes pools would drop a second volume group from LVM." WITH "Importing only the root volume group or the Qubes pools would drop a second volume group from LVM."
- REPLACE "On a repeat `--finalize`, an empty devices file now gets the PVs the filter accepts." WITH "Rerunning `--finalize` now fills an empty devices file with the accepted PVs."
- REPLACE "Should stage 3 also create the devices file, or should that be a separate change?" WITH "Should stage 3 also create the devices file, or is that a separate change?"
- REPLACE "I ran stages 4 to 6 from the same saved disk with official 4.2.5-1 and again with this commit built as an RPM." WITH "I ran stages 4 to 6 from the same saved disk with official 4.2.5-1 and with this commit built as an RPM."
- REPLACE "Stage 5 added 3 devices before and only dom0's LUKS PV after; the `qubes_dom0` write broke starting and creating qubes in all 3 attempts before and none after." WITH "Stage 5 added 3 devices before and only dom0's LUKS PV after, with `qubes_dom0` blocking qube startup and creation in all 3 tries before and none after."

### Reader

1. Stage 5 of the R4.3 upgrade can permanently register storage controlled by a running qube with dom0's LVM. The patch restores the R4.2 device filtering during the import so that dom0 doesn't keep scanning those volumes after the upgrade.

2. Users with ephemeral volatile volumes or both LVM and non-LVM pools are affected if a compromised qube runs during stage 5. The qube can supply volume group metadata that prevents users from starting or creating qubes. Default installations are unaffected.

3. Stage 5 passes the ten R4.2 filter rules to `vgs` and `vgimportdevices --all`, unless the administrator has configured a `global_filter`. Rerunning `--finalize` also populates an empty devices file, but doesn't remove previously imported entries.

4. Fedora's lvm2 lacks the filtering Qubes added for QSB-078. Reusing the old rules preserves legitimate additional volume groups that a narrower import would omit. Respecting an explicit filter preserves the administrator's device choices.

5. I'd check whether the exposure between stages 3 and 5 warrants fixing in the same PR. I'd also check that an explicit filter takes precedence, a legitimate second volume group survives the upgrade, and rerunning `--finalize` preserves existing entries. For users who already upgraded, where will the cleanup instructions be available besides the proof page?

6. I would have skimmed these sentences:
   - “I upgraded R4.2.4 to R4.3.2 with the official 4.2.5-1 and observed that stage 5 added the volatile volumes of sys-net and of a qube on a file pool.”
   - “`main` leaves it empty.”
   - “Written with AI assistance: AI models found the bug, wrote the patch and this text, and tested it in real upgrades from R4.2.4 to R4.3.2 in virtual machines, with nothing checked by hand.”

7. Yes. I'd want to see the devices file before and after the fix, confirm that qubes start normally afterward, and see which storage configurations the upgrade tests covered.
