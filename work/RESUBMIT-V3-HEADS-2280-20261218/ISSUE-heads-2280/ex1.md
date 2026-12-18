Title: `kexec_default_hashes.txt` may get outdated

## Please identify some basic details to help process the report

On `heads-EOL_UNTESTED_t530-hotp-maximized-202610092043-v0.2.1-3253-g23f7474.rom` I noticed the following bug:

**To Reproduce**
1. Change a file in `/boot/` that is in both `kexec_hashes.txt` and `kexec_default_hashes.txt`.
2. Reboot.
3. Notice that heads correctly identifies the changed file. Re-sign it.
4. Notice that heads complains during default boot that a signature check failed.
5. Notice that heads boots the OS anyway.

**Expected behavior**
Shouldn't boot and ask me to re-sign the default hashes as well.

Looks like a classic out-of-sync bug to me.
