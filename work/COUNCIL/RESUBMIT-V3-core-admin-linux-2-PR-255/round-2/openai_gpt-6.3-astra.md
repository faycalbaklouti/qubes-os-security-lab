BLOCKING: none

NON-BLOCKING:
- The smallest fix is to give LVM the host’s devices file in hostonly images and derive one from the kernel command line in generic images. The diff does that, with one extra diagnostic. | Keep both paths. The signed UKI cannot use a host-specific file.
- `module-setup.sh:8-11` owns image selection and schedules the hook once. `qubes-lvm-devices.sh:9-13` collects explicit and default mapping names; `:15-25` owns the devices file. Lines 23-24 repeat UUID normalization but emit distinct LUKS1 and LUKS2 identifiers. | Keep both records. Neither substitutes for the other.
- I searched the supplied module, sibling hook, RPM spec and repository guide for `getarg`, `getargs`, `inst_multiple`, `inst_hook`, `crypt_uuid` and `system.devices`. The sibling hook already loads the dracut library the same way, and `spec-dracut-lines.txt:7-8,23-24` already packages the new hook. | No additional helper, packaging change or applicable test fixture was apparent in the supplied files.
- `qubes-lvm-devices.sh:16` announces the restriction before the file is written. | The diagnostic is optional. Removing it leaves the filtering unchanged. No other hunk or branch should go. There are no added or modified tests, including guard-only tests.
- `qubes-lvm-devices.sh:15-25` restricts all LVM discovery in generic images when LUKS devices are named. A root LV requiring another PV will no longer boot. Without those arguments, the hook leaves discovery unchanged. | Keep the compatibility limitation explicit. No existing operator, command-line default or test changes. This is a static review; boot behavior was not verified here.

CHOICE: n/a

VERDICT: ship
