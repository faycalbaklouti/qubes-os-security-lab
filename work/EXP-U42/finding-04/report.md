# EXP-U42 finding 04: the xen-hypervisor `%post` cannot read efibootmgr 18 output, so a custom xen.efi directory keeps the old Xen

Internal lane report (ai-gateway/gemini/gemini-4-neon, refusal fallback). Public text and any patch go through the Fable/Opus writer lane.

Verdict: CONFIRMED live (nested KVM, OVMF, real R4.3.2 install, 3 arms). Kind/priority proposal: `bug:low` (only dom0s whose firmware starts `xen.efi` from a directory other than `\EFI\qubes\`; R4.1+ installs boot GRUB). Route: tracker note. Sibling of EXP-U3 finding 01 (same awk, `qubes-core-admin-linux` kernel-install plugin, held in the judge queue); this one is in `qubes-vmm-xen`.

## Code (qubes-vmm-xen release4.3 `9a0e6ec` = 4.19.6-7; same block on main `9b0525d`)

`%post hypervisor`, as installed (`rpm -qp --qf '%{POSTIN}' xen-hypervisor-4.19.6-7.fc41.x86_64.rpm`, lines 2-18):

```
EFI_DIR=$(efibootmgr -v 2>/dev/null | awk '
      /^BootCurrent:/ { current=$2; }
      /^Boot....\* / {
          if ("Boot" current "*" == $1) {
              sub(".*File\\(", "");
              sub("\\\\xen.efi\\).*", "");
              gsub("\\\\", "/");
              print;
          }
      }')
if [ -n "${EFI_DIR}" -a -d "/boot/efi${EFI_DIR}" ]; then
  cp -pf /boot/efi/EFI/qubes/xen-$XEN_EFI_VERSION.efi /boot/efi${EFI_DIR}/xen.efi
else
  cp -pf /boot/efi/EFI/qubes/xen-$XEN_EFI_VERSION.efi /boot/efi/EFI/qubes/xen.efi
fi
```

efibootmgr 18 (R4.3 ships efibootmgr-18-7) prints the file node as `/\EFI\qubes-direct\xen.efi`, not `File(\EFI\qubes-direct\xen.efi)`, so `EFI_DIR` becomes the whole entry line, the `-d` test fails and the new `xen.efi` is copied to `\EFI\qubes\`. When the firmware starts `\EFI\qubes\xen.efi` this fallback happens to be right; for any other directory the firmware keeps starting the old file. The `xen.cfg` edits further down (`smt=off`, grant-table limits) are also hard-coded to `\EFI\qubes\xen.cfg`.

## Live test (wave 7, section 17)

KVM host `aws` (host boot_id `4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725`, KSM on at L0), OVMF 2024.02 without Secure Boot, snapshot `u42-ready2` (Xen 4.19.5-2, kernel 6.18.51-1, efibootmgr-18-7). Setup: `\EFI\qubes-direct\` holds `xen.efi` = the installed `xen-4.19.5.efi` (sha256 `8df0d64a...`), the running kernel, its initramfs and a `xen.cfg`; NVRAM entry `Boot0003 "Qubes Direct Custom"` -> `\EFI\qubes-direct\xen.efi`, first in `BootOrder`. Script `poc/wave7-xenspec.sh`, log `poc/wave7.log`, serial logs `poc/17*-com1.log`.

| Arm | What ran | Result |
|---|---|---|
| before | firmware started `Boot0003` (`BootCurrent: 0003`, Xen 4.19.5); `rpm -Uvh xen-hypervisor-4.19.6-7` (shipped `%post`) | the shipped awk gives `EFI_DIR=[Boot0003* Qubes Direct Custom<TAB>HD(1,GPT,...)//EFI/qubes-direct/xen.efi]`; after the update `\EFI\qubes\xen.efi` = 4.19.6 (`f9a026b9...`) and `\EFI\qubes-direct\xen.efi` still 4.19.5 (`8df0d64a...`). Reboot through the same entry: `xen_version 4.19.5`, `xen_extra .5` while `xen-hypervisor-4.19.6-7` is installed |
| after | the installed `%post` text (`rpm -q --qf '%{POSTIN}'`, identical to the RPM file's) with only the awk program replaced, run as for an upgrade (`$1=2`) | `\EFI\qubes-direct\xen.efi` = 4.19.6 (`f9a026b9...`). Reboot through the same entry: `xen_version 4.19.6`, `xen_extra .6` |
| reverted | 4.19.5 put back into `\EFI\qubes-direct\`, shipped `%post` text run again | `\EFI\qubes-direct\xen.efi` stays 4.19.5 (`8df0d64a...`); only `\EFI\qubes\xen.efi` is refreshed |

So on such a setup a Xen update (including a security update) installs fine but the firmware keeps starting the old Xen, silently. With the default `\EFI\qubes\` directory the fallback copy happens to land in the right place.

Prototype patch (awk from the EXP-U3-ver patch, plus quoting of the destination; corrected in this lane from an earlier `gsub("\\", ...)` that awk rejects; must be rewritten by Fable before any submission): `patch/qubes-vmm-xen-spec-efibootmgr18.patch`. `git apply --check` passes on release4.3 `9a0e6ec` and on main `9b0525d` (offset -8). On an efibootmgr 18 line for `\EFI\qubes-direct\xen.efi` the patched awk prints `/EFI/qubes-direct`.
