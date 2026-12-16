# QubesOS/qubes-core-admin-linux#255: comments by people (from the GitHub snapshot of 2026-12-16T03:03Z)

## marmarek 2026-12-13T20:45:39Z

This might work as a temporary solution, but for the signed UKI build the no-hostonly mode should also be fully functional. I guess that means providing list of devices for LVM via cmdline.

## faycalbaklouti 2026-12-15T11:09:55Z

I added a cmdline hook for no-hostonly images that writes the LVM devices file at boot when the kernel command line names LUKS devices. The hook takes the list of devices from the LUKS options already there (`rd.luks.uuid=` on a default install), not from a new option, so the installer and GRUB need no change.

LVM in a no-hostonly image then uses only the listed LUKS devices. So dom0 will no longer boot if its root LV needs a PV outside that list, for example an unencrypted PV in the root VG. If the command line names no LUKS devices, the hook writes no file and LVM scans as before. Are the LUKS devices enough for the signed UKI, or should the hook also read an explicit list of devices from the kernel command line?

Written with AI assistance (patch and reply by Claude Fable 5.2, tests by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5).

No review and no inline comment on the PR.
