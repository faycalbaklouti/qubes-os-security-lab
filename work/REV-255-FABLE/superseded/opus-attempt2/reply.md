No-hostonly images now limit LVM to dom0's LUKS devices too, without a new option. When the kernel command line names LUKS devices (`rd.luks.uuid=` on a default install), a cmdline hook creates the LVM devices file from them at boot. The installer and GRUB need no change, and the signed UKI picks this up once it's rebuilt.

A root LV on a PV outside those LUKS devices no longer boots from a no-hostonly image. Should I add an option such as `rd.qubes.lvm_devices=` for extra PVs, or would you rather have an explicit device list instead of the LUKS options?

Written with AI assistance (patch and tests by Claude Fable 5.2, text by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2).
