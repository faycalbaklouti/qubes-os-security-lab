# finding-06 (hardening/UX): a look-alike /boot on another disk gets a "Missing File!" dialog whose default is "Yes, create"

Status: tracker note, low. Needs the owner to confirm and enter the card PIN.

Setup: second disk with the same Qubes install but an unsigned `/boot`, attached before the real disk. On the QEMU
board Heads cannot persist `CONFIG_BOOT_DEV` (no reflash), so it mounted the first disk's `/boot`. On real hardware
the saved boot device usually prevents this unless the attacker's disk takes over that device name or none was saved.

Observed (stock `ca3541e`): menu with valid TOTP (firmware unchanged), then on Default boot:
"ERROR: Missing File! One of the files containing integrity information for /boot is missing! If you are setting up
heads for the first time or upgrading from an older version, select Yes to create the missing files. Otherwise this
could indicate a compromise and you should select No ... Would you like to create the missing files now?"
The highlighted default button is "Yes". With a ROM that already trusts a key and a TPM counter in use, a fully
missing `kexec.sig` is not a first-time setup; a safer default would be "No".
Screenshots `tamper-second-disk-first-screen`, `tamper-second-disk-default-boot`.
