# Backup-restore tag and duplicate-IP observations: assisted lab test, no completed malicious-backup chain (#11317)

**Status, 2 December 2026: no end-to-end malicious-archive security impact demonstrated.** The former default-install HIGH/QSB placement of the *combined* restore-to-firewall chain is **RETRACTED**. [Trace 14](../../traces/14-live-paranoid-restore-tag-escalation-and-dup-ip.txt) shows genuine tag/IP and QubesDB effects, **after the lab manually created the relevant post-restore state**. Dom0 also **manually removed** the child's `backup-restore-in-progress` start-blocking tag before the firewall changed. This does not show that an unassisted untrusted backup becomes a startable, privileged qube. The original live bytes and correction notes are preserved; they are not a successful end-to-end PoC.

**What a normal user should know:** Restore metadata and duplicate IPs deserve careful review, but the published test did **not** establish that merely opening an untrusted backup in paranoid mode silently hijacks another qube's firewall. Do not disable the start-blocking restore tag or install the withdrawn changes to test that idea on a system you use.

## Verifiable, separate effects in the recorded lab

1. **Manually staged tag/feature state:** `untrusted` was given a leftover `backup-restore-mgmt` tag and `tag-created-vm-with` feature as though an incomplete restore had left them. It was then able to create `pr-minted-test` with protected-looking tags and assign a duplicate IP. This establishes an effect *conditional on those privileges already being present*, not how a malicious archive gets them and keeps them after actual restore finalization.
2. **Dom0-assisted start and firewall result:** The new child's `backup-restore-in-progress` tag blocked it from starting. After dom0 manually removed that block and started the child, live `sys-firewall`'s QubesDB key for the collided IP changed from `0000 = action=drop` to `action=accept`; the original qube still showed `0 drop` in `qvm-firewall`. This demonstrates a duplicate-IP key collision when two runnable qubes share an IP under those **assisted** conditions. It does **not** prove the full archive, automatic start, or a network packet leak from the victim after a non-assisted restore.
3. **Explicitly refuted path & retained narrower upstream bugs:** A proposed 30-second disposable auto-boot *during* paranoid restore did not bypass `backup-restore-in-progress` in the live lab, and `RestoreInDisposableVM` (`qubesadmin/backup/dispvm.py:170-176, 321, 368-380`) **never** adds `backup-restore-mgmt` or `tag-created-vm-with` to benign restored VMs (only to `disp-backup-restore`). However, **three narrower upstream source defects remain valid and open for split defense-in-depth fixes**: (a) `85-admin-backup-restore.policy:18,21` + `finalize_tags()` (`dispvm.py:251-268`) do not prohibit or strip `backup-restore-mgmt`, `backup-restore-storage`, `tag-created-vm-with`, or `autostart` if set onto a restored VM during restore; (b) `AdminExtension.on_tag_add()` (`qubes/ext/admin.py:212-220`) stamps `tag-created-vm-with` tokens without filtering `PROTECTED_TAG_PREFIXES`; and (c) `NetVMMixin.ip` (`qubes/vm/mix/net.py:133-145, 503-523`) enforces no cross-VM IP uniqueness (`clone=True`) and keys `/qubes-firewall/<ip>/` solely by IP. The former [advisory URL](../../advisories/01-in-qubes-threat-model-qsb/03-HIGH-paranoid-backup-restore-tag-escalation-and-dup-ip.md) is retained as a visible retraction.

## Read-only scope check in dom0

The following lists existing tags/features and IP settings. **It cannot prove exploitation or package vulnerability**; protect the output because VM names and network configuration are private:

```bash
qvm-ls --fields NAME,IP
vm=your-restored-qube  # replace with the name of a VM you own
qvm-tags "$vm" list
qvm-features "$vm" tag-created-vm-with
qvm-prefs "$vm" ip
```

If tags like `backup-restore-in-progress` or `backup-restore-mgmt` remain, do **not** remove them merely to run this check: removing the in-progress tag was the manual assistance that made the lab child startable. Compare IPs and firewall rules using normal administrative review before starting a restored VM. There is **no safe, universally verified cleanup command or complete fix** in this report.

## Both old bundles and the isolated draft are blocked

- [Third-pass patch 03 — WITHDRAWN](../../patches/third-pass/03-qubes-core-admin-firewall-restore-devices.patch) bundled a global duplicate-IP setter that could prevent `qubesd` startup on an existing system, an unrelated expiry error, and refuted device-policy changes. [Third-pass patch 04 — WITHDRAWN](../../patches/third-pass/04-qubes-core-admin-client-paranoid-restore-and-qvm-template.patch) mixed restore cleanup with unrelated template-key policy and did not safely handle partial cleanup/next restore. Both old URLs are non-applicable notices; [exact original bytes and hashes](../../patches/WITHDRAWN.md) are preserved for forensic review only.
- A narrower unpublished restore-tag draft was tested against an in-file `FakeQubesdState` and passed its unit suite on `main`/`release4.3`, but a **second hostile review found it unsafe**: `run()` can return success when end-of-restore cleanup failed, and a disappearing auto-cleaned restore DispVM can cause `kill()` to raise before backup access and restored tags are finalized. A non-dom0 management caller may also fail reading `dom0` tags. The full real `QubesAdminAPI`/qrexec policy path, real archive, live lab and duplicate-IP path remain untested. Do **not** publish that scratch patch as a fix or infer a passing independent review from passing mock tests.

## Minimum independent proof before requesting approval

Use a throwaway, fully updated Qubes OS 4.3.2 environment with `latest` and `security-testing` packages, **not** the preserved shared dom0 when transports are down. Run an authenticated benign archive through the real `BackupRestore` + real `qubesd`/qrexec policy with an ordinary VM, record before/after tag/feature values and whether it can start, then separately test a duplicate-IP candidate with a live network/packet negative. Inject failures in feature removal, auto-cleaned DispVM shutdown, partial restore, a second restore, and a non-dom0 management caller; assert the command exits **nonzero** whenever tags cannot be safely removed and other VMs remain protected. Build and test narrowly split patches against current `main` and `release4.3`, with independent Fable + Gemini review. Until these steps are recorded, **no QSB classification, patch approval or security-team request is justified by this chain**.
