# finding-01: upstream fwupd `qubes-fwupdmgr update-heads` takes unsigned metadata and writes an attacker-chosen ROM into dom0's /boot

Status: tracker-only. Not in Qubes OS R4.3.2. Same root cause as the held item `EXP-U3-ver-fwupd-jcat-issue`
(`fwupd__fwupd__contrib-qubes-jcat-unsigned`); this note adds the end-to-end `update-heads` run that proof marked
"not run". fwupd's issue tracker does not accept AI-filed issues (see the held item), so nothing is queued.

## Who, what, where

- Attacker: a compromised UpdateVM (it serves whatever metadata and `.cab` it wants to dom0).
- Code: upstream `fwupd/fwupd` `main` `d6f859f12d` (14 Dec 2026), `contrib/qubes/src`: `heads_update()` ->
  `_download_metadata()` -> `FwupdReceiveUpdates._jcat_verification()` treats `jcat-tool verify` exit 0 as signed.
  A `.jcat` holding only a SHA-256 of the forged file passes. `_parse_heads_updates()` then takes the URL and
  SHA-256 of the `.cab` from that unsigned XML, and `_copy_heads_firmware()` writes its `firmware.rom` to
  `/boot/updates/<version>/` in dom0.
- Shipped R4.3.2 (`fwupd-qubes-dom0-2.0.16-3.fc41`, patch `0011-qubes-replace-PGP-with-PKCS-7-verification.patch`):
  dom0 checks a detached `.p7b` over the exact metadata bytes with `openssl cms -verify -purpose codesign`, and
  rejected every forged case below.

## Result (nested Qubes OS 4.3.2 lab, KSM on at L0; throwaway UpdateVM; same stand-in for both arms)

| Case sent by the UpdateVM | shipped R4.3.2 | upstream `main` (with the `_check_updatevm` wait fixed, see finding-02) |
|---|---|---|
| G: metadata signed by the trusted CA, genuine `.cab` | accepted, genuine ROM written | accepted, genuine ROM written |
| F1: forged metadata, `.jcat` with only its SHA-256 | refused (no `.p7b`) | **accepted; attacker ROM written to `/boot/updates/0.2.9/firmware.rom`** |
| F1 again, with dom0's real `/etc/pki/fwupd` (no harness trust change) | - | **accepted; same attacker ROM** |
| F2: forged metadata + the genuine signature of G | refused (CMS verification failure) | refused (`jcat-tool` verification failed) |
| F3: forged metadata signed by an untrusted CA | refused (self-signed certificate in chain) | refused (`jcat-tool` verification failed) |

Verbatim transcripts: `poc/matrix-run4.log`. Harness: `poc/run_case.py` (lab stubs listed in its docstring:
fixed Heads/ThinkPad `fwupdtool hwids` text because the lab boots SeaBIOS, throwaway UpdateVM instead of the
global pref, dom0 cache and `/boot/updates` redirected to scratch, test CA in place of the LVFS CA except in the
`real-pki` run). Stand-in: `poc/vm_case.sh`, `poc/serve_case.py`, `poc/build.sh`, `poc/standin-evidence/`.

## Why it is low

1. Not shipped by Qubes; R4.3.2 has the PKCS#7 check.
2. Upstream `main` cannot reach the download today: finding-02 makes every download fail first.
3. LVFS publishes no `heads.*` firmware (adv32, 12 Dec), so there is no real update for an attacker to replace.
4. Heads master `ca3541e` never reads `/boot/updates` (`grep -rn 'boot/updates' initrd/` is empty). A ROM only gets
   flashed if the owner copies it to a USB stick and picks it in "Flash/Update the BIOS", where a `*.rom` gets a
   "Flash ROM without integrity check?" prompt that shows its SHA-256 (`initrd/bin/flash-gui.sh:147-149`).

Fix: upstream should do what Qubes patch 0011 does (verify the detached PKCS#7 over the exact bytes), or require
`jcat-tool verify` output to contain a `PASSED pkcs7` line, the rule `_jcat_verification_without_postquantum()`
already applies for the post-quantum fallback.
