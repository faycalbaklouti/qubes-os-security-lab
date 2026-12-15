# EXP-U25-btrfs-devices-file: done (judge JQ-EXP-U25-ver, 2026-12-14T03:59:23Z)

Posted https://github.com/QubesOS/qubes-issues/issues/11413 at 2026-12-14 03:56 UTC.

- Title: `Btrfs installs have no LVM devices file, so a qube can block an LVM pool added later [sec:low]`
- Created with GraphQL `createIssue`: repositoryId `R_kgDOAeTFYg`, issueTemplate `Minor bug report (Markdown template)`, issueTypeId `IT_kwDOAJvXVc4AEsbi`. Result checked: label `P: minor`, type `Bug`, the six official headings, 4 of 4 folds, last line `Written with AI assistance.`, body identical to the final text (15,833 characters).
- No PR goes with it: the fix belongs in the installer or first-boot setup and was not built or tested; the issue says so and gives the tested workaround (`lvmdevices --adddev` next to `pvcreate`, also a repair).

## Priority call: sec:low
Kind `sec`: it's setup (a) of QSB-078 (an LVM pool next to a non-LVM pool) on R4.3, where the protection now depends on the devices file. marmarek's completion note on #9421 assumes the installer's file makes LVM "not look at other devices at all"; a Btrfs install has no such file, and `pvcreate` doesn't create one if any volume group is visible. Shown live: a qube on the Btrfs pool blocks start, create and resize in the pool the user added. The secondary-storage guide (qubes-doc `user/advanced-topics/secondary-storage.rst`) has no devices-file step, so a user following it lands in this state.
Priority `low`: a Btrfs install with a second LVM pool is uncommon, only that pool is hit, the block ends when the qube stops, and no data access was shown. Minor template to match.
I considered keeping it in the tracker as a non-security bug (EXP-RULES treats DoS-only as non-security). I didn't, for the same reason as the upgrade PR: the project's own QSB-078 treats this class as security, and the text claims nothing beyond the blocked pool.

## Gates
1. Not user-reported; as a security item it is exempt from the existing-reports-first steer. Duplicate searches at 03:47 and 03:56 UTC (`"devices file"`, `system.devices`, `lvmdevices`, `"Not creating system devices file"`, `"Multiple VGs found with the same name"`, Btrfs plus LVM) found only our own #11407 (a different problem: the initramfs) and closed #9421.
2. No PR to review; the fix direction (create a valid empty devices file at install time, as stage 5 of the upgrade tool already does) is stated as untested. The companion qubes-doc one-liner was not sent: outside this item, and EXP-U28's qubes-doc items are already queued.
3. Live lab demonstration with controls (no visible VG: file created; empty file first: protected; file removed: fails again; `--adddev` in both orders; repair). The four folds each back one claim in Additional information. Proof permalink checked (HTTP 200, identical to the lane copy).
4. Matrix inbox checked right before posting: no invisiblethingslab.com message after 13 Dec 00:25 UTC.

## Changes against the planned text
- QSB-078 is now a link.
- Added one sentence after the installer paragraph: "When stage 5 does find volume groups, it also imports a running qube's volume that carries one; QubesOS/qubes-dist-upgrade#26 fixes that." The PR's timeline shows the cross-reference.
- Everything else unchanged.

## Not claimed
Same as the upgrade item: the two-family cross-check of the verdict is incomplete (Gemini ran vb-03-v2 and vb-03b, Fable wrote the verdict, this judge is Opus 5.5). Nothing posted claims otherwise.
