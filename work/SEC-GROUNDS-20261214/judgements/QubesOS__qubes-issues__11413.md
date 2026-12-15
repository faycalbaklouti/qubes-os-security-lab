# QubesOS/qubes-issues#11413

Btrfs installs have no LVM devices file, so a qube can block an LVM pool added later [sec:low]

Decision: changed (security grounds added to the first lines).

Inserted text:

That lets a compromised qube stop dom0 from using the user's new pool: while it runs, qubes in that pool don't start and can't be created or resized. Keeping LVM metadata that qubes write away from dom0's LVM is what the devices file is for (setup (a) of [QSB-078](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt)). The nested 4.3.2 lab run below shows only this denial of service, no access to other qubes' data.
