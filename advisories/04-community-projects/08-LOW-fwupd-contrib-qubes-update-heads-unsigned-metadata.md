# fwupd Qubes tools: `update-heads` accepts firmware metadata without a signature

A compromised UpdateVM can make the dom0 part of upstream fwupd's Qubes tools accept forged firmware metadata that has a SHA-256 checksum and no signature. With that metadata, `qubes-fwupdmgr update-heads` puts a ROM chosen by the attacker into `/boot/updates` in dom0 and offers to restart. This needs a dom0 that runs the upstream `contrib/qubes` code of fwupd 2.1.1 to 2.1.10, on a Heads machine where the user runs the experimental `update-heads` command. In a Qubes OS 4.3.2 VM, the upstream code accepted the forged metadata and wrote the attacker's ROM to a stand-in for `/boot/updates`. The shipped package rejected the same input.

dom0 doesn't trust the UpdateVM, so the dom0 tools must check a signature on what it passes along. Heads doesn't flash the file by itself: neither Heads `ca3541e` nor its master branch of 16 December 2026 has code that reads `/boot/updates`. The test stopped once the file was written.

Rating: low. Qubes OS 4.3.2 doesn't ship this code, and `update-heads` is experimental and needs a Heads machine. On 16 December 2026 neither the stable nor the testing metadata of LVFS had a Heads component, so the command has no real update to fetch. The attacker doesn't need one, because the forged metadata can name any release.

[fwupd](https://github.com/fwupd/fwupd) is a third-party project, and this page is not a Qubes Security Bulletin. The test ran fwupd `main` at `d6f859f12d` with one change. The release range comes from the tagged source.

## What happens

dom0 copies the metadata and its jcat file from the UpdateVM and checks them with `jcat-tool verify` ([source][src-jcat]). Exit status 0 counts as a valid signature. But that command checks whatever entries the jcat file holds and doesn't require a signature among them. So a jcat file with only a SHA-256 of the forged file passes.

For `qubes-fwupdmgr refresh`, the fwupd daemon checks the metadata again and requires a signature, as the [earlier proof of the check][pjcat] notes. `update-heads` has no such second check. It takes the Heads release and its archive checksum from the metadata, downloads the archive through the UpdateVM, and writes the ROM from it to `/boot/updates/<version>/firmware.rom`.

A separate bug on fwupd `main` prevents all downloads ([audit notes][audit]). The test added the missing wait to reach this path. Releases 2.1.1 to 2.1.10 have the jcat check but not the download bug.

## Qubes OS

Qubes OS 4.3.2 ships `fwupd-qubes-dom0` 2.0.16 from [QubesOS/qubes-fwupd][qfwupd]. Its patch [`0011-qubes-replace-PGP-with-PKCS-7-verification.patch`][p0011] checks a detached PKCS#7 signature against the exact metadata bytes with `openssl cms`. No Qubes OS package carries the 2.1 code yet: QubesOS/qubes-fwupd was still at 2.0.16-4 on 16 December 2026. A Qubes OS release that moves dom0 to fwupd 2.1 or later would lose this protection unless it keeps the patch.

## Am I affected?

Only if dom0 runs upstream fwupd's `contrib/qubes` code and you use `qubes-fwupdmgr update-heads`. Check in dom0:

```sh
grep -c '_p7b_verification' /usr/share/qubes-fwupd/src/fwupd_receive_updates.py
```

On Qubes OS 4.3.2 it prints a number above 0: dom0 has the PKCS#7 check of patch 0011 and isn't affected. It prints 0 for the upstream code, which relies on `jcat-tool verify` alone.

## Workaround

Keep dom0 on the Qubes OS build of `fwupd-qubes-dom0`. If dom0 runs the upstream code, don't run `qubes-fwupdmgr update-heads` until its check requires a signature. No other workaround was tested.

## How to check a fix

Case B in the [earlier proof][pjcat] builds a jcat file with only a SHA-256 and runs the dom0 check. A fixed check must print REJECTED. In the [end-to-end proof][proof], a fix makes case F1 fail like cases F2 and F3.

## Fix state

On 16 December 2026, the main branch of fwupd (585094d5) still accepts a jcat file without a signature. As of 14 December no upstream issue or pull request covered it. This tracker didn't file an issue, because fwupd's issue forms ask the reporter to confirm that no AI agent filed it. On 17 December 2026 the audit sent the fix as the pull request [fwupd/fwupd#11617](https://github.com/fwupd/fwupd/pull/11617), which makes dom0 require a PKCS#7 signature on the metadata ([test record](../../proofs/fwupd__fwupd__qubes-metadata-pkcs7/README.md)). On 19 December 2026, hughsie, a fwupd maintainer, wrote on the pull request: "I am getting a bit frustrated by the amount of code the qubes support requires. Now that jcat is handled inside fwupd, we shouldn't really be requiring to use `jcat-tool verify`".

On 20 December 2026 he requested changes and wrote about the OpenSSL check: "yet another external tool seems kinda crazy". The audit agreed that dom0 shouldn't need OpenSSL or `jcat-tool verify`. It asked whether to remove `update-heads` or have it read its release from metadata fwupd already verified ([reply](https://github.com/fwupd/fwupd/pull/11617#discussion_r4995146637)).

Later that day marmarek, the Qubes OS project lead, answered hughsie. He showed `jcat-tool verify` accepting a jcat file with only hashes. He wants "some standalone verification in front of" the fwupd daemon. He also asked whether fwupd plans to support Heads updates itself ([comment](https://github.com/fwupd/fwupd/pull/11617#issuecomment-7895558828)). The pull request is still open.

## Evidence

[Run 4][run4] (dom0 in a terminal):

| Input from the UpdateVM | Qubes OS 4.3.2 package | upstream `main` with the wait |
|---|---|---|
| G: genuine metadata, signed by the test CA | accepted | accepted |
| F1: forged metadata, jcat file with only a SHA-256 | rejected | **accepted, attacker's ROM written** |
| F2: forged metadata with the signature of G | rejected | rejected |
| F3: forged metadata signed by an untrusted CA | rejected | rejected |

A test CA took the place of the LVFS CA. One more F1 run used dom0's real `/etc/pki/fwupd` and gave the same result, because F1 has no signature to check. F1 output:

```text
firmware.xml.xz:
    PASSED sha256: OK
...
Heads Update == 0.2.9 available at <dom0-workdir>/m5/scratch/boot-updates/0.2.9

An update requires a reboot to complete.
Do you want to restart now? (Y|N)
RESULT=returned rc=0
WRITTEN <dom0-workdir>/m5/scratch/boot-updates/0.2.9/firmware.rom sha256=1eb56a2b59b9bdcc99d6a41df540df4f99b4ef3dee1e7e33493a9bb634f59523 content=b'EVIL-ROM-ATTACKER-CONTROLLED\n'
```

A second test system confirmed that the upstream check accepts a jcat file with only a SHA-256 when it uses dom0's real `/etc/pki/fwupd`. On the same system the shipped check refused a bogus signature. The [proof folder][proof] has the setup, all runs, the scripts and the stand-in certificates, and the [audit notes][audit] list the other findings.

[audit]: ../../docs/audits/exp-u48-2026-12-14.md
[p0011]: https://github.com/QubesOS/qubes-fwupd/blob/6029cc32f93ce0031c886dd0c4478e65bf4a2e24/0011-qubes-replace-PGP-with-PKCS-7-verification.patch
[pjcat]: ../../proofs/fwupd__fwupd__contrib-qubes-jcat-unsigned/README.md
[proof]: ../../proofs/fwupd__fwupd__update-heads-e2e/README.md
[qfwupd]: https://github.com/QubesOS/qubes-fwupd
[run4]: ../../proofs/fwupd__fwupd__update-heads-e2e/logs/matrix-run4.log
[src-jcat]: https://github.com/fwupd/fwupd/blob/d6f859f12d/contrib/qubes/src/fwupd_receive_updates.py

Models used: finding and runs by Claude Opus 5.5, verification by Gemini 4 Neon, text by Claude Opus 5.5, review of the 19 and 20 December fix state by GPT 6.3 Astra.

Written with AI assistance.
