# OEMDRV: two sentences in our own records that the 14 December boots correct

Found while reworking QubesOS/qubes-anaconda#43 on 14 December 2026. Both are about our texts, not about Qubes OS code. Neither needs a post of its own.

## The issue text says the OEM entry is not affected

Our text on QubesOS/qubes-issues#11406 says the `QUBES_OEM` boot entry is not affected. That is right for the kickstart and wrong for the driver update. The released installer applies a driver update from an `OEMDRV` volume in every boot that did not ask for the driver disk menu, also with `inst.ks=hd:LABEL=QUBES_OEM`.

How to see it: run `qubes-oem-main` in the #43 proof folder. The boot has a `QUBES_OEM` and an `OEMDRV` drive and the OEM entry's arguments. Its console shows the driver-update marker and the `QUBES_OEM` kickstart marker.

What to do: correct that sentence when the issue body is next edited. Don't post a comment for it.

## The PR body says the hook scripts came from a built RPM

The body of QubesOS/qubes-anaconda#43 says the patched hook scripts were "taken from an `anaconda-dracut` RPM built from this branch". On 12 December they were taken from the patched source tree after `rpmbuild -bp`. The scripts are plain files that the build copies unchanged, so the result does not change, but the sentence is wrong.

How to see it: the README of the 12 December record (`proofs/QubesOS__qubes-anaconda__no-auto-oemdrv/`) names the command, `rpmbuild -bp --nodeps`. Its build log ends after the patches are applied and has no `Wrote:` line for an RPM.

What to do: nothing more than the revision does. The new PR text describes the 14 December boots, which use scripts from built RPMs. The builder job's RPM has byte-identical scripts. The 12 December record stays as it is, because its README states the step correctly.

## One upstream comment is now stale

After patch 0048, the comment in the `cdrom` case of `dracut/kickstart-genrules.sh` still mentions the "5 sec wait for OEMDRV feature". It was left alone on purpose: a comment-only hunk in upstream code would have to be carried through every rebase.

Models used: finding by Claude Fable 5.2, text by Claude Fable 5.2.

Written with AI assistance.
