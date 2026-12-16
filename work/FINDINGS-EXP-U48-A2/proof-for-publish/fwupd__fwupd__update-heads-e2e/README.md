# fwupd `update-heads` with forged metadata from the UpdateVM, on Qubes OS 4.3.2

Upstream fwupd's Qubes tools accepted forged firmware metadata with only a SHA-256 checksum and no signature. dom0 wrote the attacker's ROM to a stand-in for `/boot/updates` and offered to restart for the update. The Qubes OS 4.3.2 package rejected all three forged inputs. Two non-security bugs: upstream `main` fails every download because it doesn't wait for `xl list`. Both versions fail to download when output isn't a terminal.

[Advisory 08][adv08] covers the security issue, the [audit notes][audit] the two bugs.

## Setup

| Part | Version |
|---|---|
| dom0 | Qubes OS 4.3.2 under KVM: `fwupd-qubes-dom0-2.0.16-3.fc41`, `fwupd-2.0.16-1.fc41`, `libjcat-0.2.5-1.fc41`, `openssl-3.2.6-2.fc41`, `gcab-1.6-7.fc41`, `xen-hypervisor-4.19.6-7.fc41`, kernel 6.18.66-2 |
| UpdateVM | a throwaway qube from `fedora-44-xfce` with `fwupd-qubes-vm-2.0.16-3.fc44` and `libjcat-0.2.6-1.fc44` |
| Upstream code | the `contrib/qubes` dom0 code of [`fwupd/fwupd`][fwupd] `main` at `d6f859f12d`, run from a copy in dom0 |

The KVM host had KSM on. None of these results depend on timing or memory.

The UpdateVM, a throwaway qube, served the metadata and the archive from a local HTTPS stand-in for `fwupd.org`. [`scripts/run_case.py`](scripts/run_case.py) sets the rest. A test CA replaced the LVFS CA, except in one extra run with dom0's real `/etc/pki/fwupd`. The dom0 cache and `/boot/updates` pointed to a scratch folder. The test used fixed Heads hardware IDs because the lab boots SeaBIOS.

A second upstream run made `_check_updatevm()` wait for `xl list`, as in the [patch](patch/0001-qubes-wait-for-xl-list-in-_check_updatevm.diff). On its own, that patch would open the unsigned path on `main` too.

## Cases

[`standin-evidence/cases.txt`](standin-evidence/cases.txt) lists the jcat contents and hashes of each case.

| Case | What the UpdateVM sends |
|---|---|
| G | genuine metadata and ROM, signed by the test CA |
| F1 | forged metadata naming an attacker's ROM, with a jcat file that has only a SHA-256 of it |
| F2 | the forged metadata with G's signature |
| F3 | the forged metadata signed by a second self-made CA that dom0 doesn't trust |

## Results

Run 4 ([`logs/matrix-run4.log`](logs/matrix-run4.log)) used a terminal in dom0.

| Case | Qubes OS 4.3.2 package | upstream `main` | upstream `main` with the wait |
|---|---|---|---|
| G | accepted, genuine ROM written | not run | accepted, genuine ROM written |
| F1 | rejected: "Copying metadata signature failed!!" | rejected: "update-vm is not running!!" | **accepted, attacker's ROM written** |
| F2 | rejected: CMS verification failure | not run | rejected: "jcat-tool: Verification failed" |
| F3 | rejected: self-signed certificate in chain | not run | rejected: "jcat-tool: Verification failed" |
| F1 with dom0's real `/etc/pki/fwupd` | not run | not run | **accepted, attacker's ROM written** |

F1 with the wait (lines 180 to 195):

```text
firmware.xml.xz:
    PASSED sha256: OK
...
Update file downloaded successfully
...
Heads Update == 0.2.9 available at <dom0-workdir>/m5/scratch/boot-updates/0.2.9

An update requires a reboot to complete.
Do you want to restart now? (Y|N)
RESULT=returned rc=0
WRITTEN <dom0-workdir>/m5/scratch/boot-updates/0.2.9/firmware.rom sha256=1eb56a2b59b9bdcc99d6a41df540df4f99b4ef3dee1e7e33493a9bb634f59523 content=b'EVIL-ROM-ATTACKER-CONTROLLED\n'
```

Run 2 ([`logs/matrix-run2.log`](logs/matrix-run2.log)) ran without a terminal. The upstream F1 download failed: `qvm-run: error: --color-output must be used with --filter-escape-chars`. The shipped package rejected even G (`unsuitable certificate purpose`), so run 2 is excluded from the signature results.

## The two bugs

On upstream main, `_check_updatevm()` reads the exit status of `xl list` before the command finishes, so it always reports the UpdateVM as not running. With a fake `xl` that sleeps 0.3 seconds and exits 0, the check returns False on main, True with the patch and False after reverting it ([log](logs/check-updatevm-three-arms.txt)).

The download step asks `qvm-run` for coloured output without `--filter-escape-chars`. `qvm-run` requires that filter for coloured output and enables it automatically on a terminal. [`logs/qvm-run-color-arms.txt`](logs/qvm-run-color-arms.txt) shows that on the 4.3.2 dom0, the shipped flags give rc 2 in a pipe. Adding `--filter-escape-chars` or using a terminal with the shipped flags passes the check.

## Verification

A second run checked the claims on fwupd `main` at `735f9a6` and on another Qubes OS 4.3.2 test system. Audit numbers: 01 unsigned metadata, 02 missing wait, 03 colour flags.

- [verification/01-fwupd-release-tags-and-check-updatevm-arms.txt](verification/01-fwupd-release-tags-and-check-updatevm-arms.txt): the jcat check (commit `575b0f082`) is in every release from 2.1.1 to 2.1.10. Only `main` has `3b632568a`, which removed the wait. Every tag lacks `--filter-escape-chars` on the download. The log repeats the three wait tests and shows how version comparison handles `..` and `/` in strings.
- [verification/02-second-lab-jcat-and-qvm-run.txt](verification/02-second-lab-jcat-and-qvm-run.txt): with dom0's real `/etc/pki/fwupd`, the upstream check accepted a jcat file with only a SHA-256. The shipped check refused a bogus signature.

## How to reproduce

1. `scripts/build.sh` builds the stand-in content in dom0: the test CA, the signer, a TLS certificate for the stand-in, and the four cases.
2. `scripts/vm_case.sh` and `scripts/serve_case.py` serve one case from the UpdateVM at fwupd.org's address.
3. `scripts/run_case.py` runs either version of `update-heads` in dom0 against that case and reports what reached the scratch folder.

[`standin-evidence/`](standin-evidence/) has the metadata for G and F1. The tracker excludes `.pem` files, so the four test certificates aren't published, and neither are their private keys. Each `scripts/build.sh` run makes new keys, so a rerun gives new fingerprints.

| File | Role | Made by |
|---|---|---|
| `lvfs-ca.pem` | stand-in LVFS CA certificate, self-signed (`CN=TEST LVFS CA`) | `build.sh` line 7 |
| `sign.pem` | stand-in signer certificate, issued by `lvfs-ca.pem`, signs case G | `build.sh` lines 8 to 10 |
| `atk-ca.pem` | second self-signed CA with the same name, untrusted by dom0 (case F3) | `build.sh` line 61 |
| `atk.pem` | signer certificate issued by `atk-ca.pem`, signs case F3 | `build.sh` lines 62 and 63 |

SHA-256 fingerprints of the certificates, from `openssl x509 -in <file> -noout -fingerprint -sha256`:

```text
lvfs-ca.pem  46cc3eb7f831035f72ae8ae8dec1bea1a201fbd7242ec29687c25f554e2c7288
sign.pem     718b1dfac6f653438558ca1ed2e5f1884b87344ea637d5b54cce2b8cd9420e05
atk-ca.pem   7a71d89193d5403afbd98f8e2366405690eafe3a8e674eef3782e1cbf32b7205
atk.pem      c5d3f78ca27c8b45c0934e481fcf47bbefce1509f8b821c954a18b5f0a119106
```

## Not tested

- A write to the real `/boot/updates`, and a Heads machine flashing the file. Neither Heads `ca3541e` nor its master branch of 16 December 2026 has code that reads `/boot/updates`.
- fwupd 2.1.x release packages. The release range comes from the tagged source.
- Real LVFS metadata. Neither stable nor testing metadata had a Heads component on 16 December 2026.

[adv08]: ../../advisories/04-community-projects/08-LOW-fwupd-contrib-qubes-update-heads-unsigned-metadata.md
[audit]: ../../docs/audits/exp-u48-2026-12-14.md
[fwupd]: https://github.com/fwupd/fwupd/tree/d6f859f12d

Models used: test harness, runs and the patch by Claude Opus 5.5, verification by Gemini 4 Neon, text by Claude Opus 5.5.

Written with AI assistance.
