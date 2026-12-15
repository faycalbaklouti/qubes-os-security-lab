# Tracker note: stage 5 of the R4.3 upgrade reads a failed `vgs` as "no volume groups" (not security, not sent)

Stage 5 of the R4.3 upgrade chooses between importing LVM devices and writing an empty devices file by the output of `vgs`, not by its exit status. If `vgs` failed and printed nothing, stage 5 would write an empty devices file, and LVM in dom0 would then use no device.

I could not reproduce this. I found no failure of `vgs` that leaves the next command working. With an unparsable lvm.conf both commands fail with exit status 4, and the upgrade stops in its error handler (`PR-26/checks/lvmconfig.txt`, case 5).

The test is line 565 of `scripts/qubes-dist-upgrade-r4.3.sh` on `main` 2e50777:

```
if [ -n "$(vgs)" ]; then
    vgimportdevices --all
else
    lvmdevices --refresh --update
fi
```

A review of the revision of QubesOS/qubes-dist-upgrade#26 pointed this out. The revision keeps the logic of that line as it is on `main`. Making the exit status of `vgs` fatal would change which upgrades complete, and no reproduced failure stands behind it.

No user has reported this, so it stays in the tracker.

Models used: finding by GPT 6.3 Astra in a review round, verification by Claude Fable 5.2, text by Claude Fable 5.2.

Written with AI assistance.
