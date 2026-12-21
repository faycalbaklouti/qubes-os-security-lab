# Class check for X44-0368 (`xen/crypto/rijndael.c`)

Original chunk class in `scope.tsv` / `chunks.tsv`: `BOOT` ("boot, CPU and platform init, firmware tables (ACPI, EFI, DMI, MP), dom0 kernel loading and decompression").

- **Moved to `G` (guest-reachable):** 0 functions.
- **Moved `BOOT -> D0`:** 2 functions (`rijndaelKeySetupEnc`, `rijndaelEncrypt`).
- **Unchanged (compiled out in Qubes `r44`):** 6 functions (`rijndaelKeySetupDec`, `rijndaelDecrypt`, `rijndael_set_key_enc_only`, `rijndael_set_key`, `rijndael_decrypt`, `rijndael_encrypt`).

## Functions moved from `BOOT` to `D0`

### 1. `rijndaelKeySetupEnc` (`xen/crypto/rijndael.c:730-809`) — `BOOT -> D0`
### 2. `rijndaelEncrypt` (`xen/crypto/rijndael.c:864-1045`) — `BOOT -> D0`

**Justification:** Neither function executes at boot or parses firmware tables (neither is `__init`, and `tboot_probe`, `tboot_protect_mem_regions`, and `tboot_parse_dmar_table` do not call `vmac` or `rijndael`). Both functions execute only at runtime during dom0-initiated ACPI S3 suspend and resume when Intel TXT measured launch (`tboot=<pa>`) was configured at boot, matching the `D0` definition in `scope.tsv` (the same class assigned to `xen/arch/x86/acpi/power.c`).

**Verified call path (dom0-only, not `G`):**
1. `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:254`): enforces `xsm_platform_op(XSM_PRIV, op->cmd)`. With `# CONFIG_XSM is not set` in Qubes `r44` (`xen/.config`), `xen/include/xsm/dummy.h:606-610` maps `XSM_PRIV` to `is_control_domain(current->domain)` (dom0 only; HVM/PVH qubes, stub domains, and driver domains are rejected with `-EPERM`).
2. `case XENPF_enter_acpi_sleep` (`xen/arch/x86/platform_hypercall.c:501-502`) -> `acpi_enter_sleep()` (`xen/arch/x86/acpi/power.c:330,381`) -> `enter_state_helper()` (`power.c:320-323`) -> `enter_state(ACPI_STATE_S3)` (`power.c:172`).
3. Suspend path: `enter_state()` (`power.c:237`) -> `do_suspend_lowlevel()` (`xen/arch/x86/acpi/wakeup_prot.S:31`) -> `acpi_enter_sleep_state(3)` (`power.c:452,456-458`, gated on `tboot_in_measured_env()`) -> `tboot_sleep(ACPI_STATE_S3)` (`power.c:406,448`) -> `tboot_shutdown(TB_SHUTDOWN_S3)` (`xen/arch/x86/tboot.c:295,322,355-357`). (The other caller `machine_restart()` at `xen/arch/x86/shutdown.c:567` passes `TB_SHUTDOWN_REBOOT`, which does not enter the `TB_SHUTDOWN_S3` branch.)
4. Resume path: `enter_state()` (`power.c:239`) -> `tboot_s3_resume()` (`xen/arch/x86/tboot.c:476,478,482,487,492`, gated on `tboot_in_measured_env()`).
5. Both S3 paths call `tboot_gen_domain_integrity()`, `tboot_gen_frametable_integrity()`, and `tboot_gen_xenheap_integrity()` (`tboot.c:197,237,267`) -> `vmac_set_key()` (`xen/crypto/vmac.c:927,934,939,949,960`) and `vmac()` (`xen/crypto/vmac.c:877,905`) -> `aes_key_setup` / `aes_encryption` macros (`xen/include/crypto/vmac.h:66-73`) -> `rijndaelKeySetupEnc()` and `rijndaelEncrypt()`.

**Why not `G`:** No untrusted domain can invoke `XENPF_enter_acpi_sleep`, and even when dom0 invokes it on a TXT-measured host, no guest-controlled bytes are passed into `rijndaelKeySetupEnc` (receives `g_tboot_shared->s3_key` and constant `128`) or `rijndaelEncrypt` (receives constant `Nr = 10`, fixed key-derivation counter blocks in `vmac_set_key`, and a local zeroed 16-byte `nonce` in `vmac`). Guest domain pages hashed in `tboot_gen_domain_integrity()` are passed only to `vmac_update()` in `xen/crypto/vmac.c`, which performs NH/polynomial hashing and does not invoke `rijndael.c`.
