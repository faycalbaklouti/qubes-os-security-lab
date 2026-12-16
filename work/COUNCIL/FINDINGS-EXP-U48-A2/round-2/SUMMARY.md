# Council FINDINGS-EXP-U48-A2, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 17 cuts applied, 0 not found | - | - | 55 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 43 s |
| cut proof-heads-README.md: openai/gpt-6.3-astra | 20 cuts applied, 0 not found | - | - | 36 s |
| reader proof-heads-README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |
| cut proof-fwupd-README.md: openai/gpt-6.3-astra | 16 cuts applied, 0 not found | - | - | 35 s |
| reader proof-fwupd-README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |
| cut proof-aem-README.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 27 s |
| reader proof-aem-README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U48-A2/round-2/cut-docs.patch` (17 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "In a test on Qubes OS 4.3.2 in a virtual machine, the upstream code accepted the forged metadata and wrote the attacker's ROM into the folder that stood in for `/boot/updates`. The Qubes OS 4.3.2 package rejected the same input." WITH "In a Qubes OS 4.3.2 VM, upstream accepted the forged metadata and wrote the attacker's ROM to a stand-in for `/boot/updates`. The shipped package rejected the same input."
- REPLACE "The test ran fwupd `main` at `d6f859f12d` with one change, explained below." WITH "The test ran fwupd `main` at `d6f859f12d` with one change."
- REPLACE "The releases 2.1.1 to 2.1.10 don't have that bug, and they already have the jcat check." WITH "Releases 2.1.1 to 2.1.10 have the jcat check but not the download bug."
- DELETE "That check rejected all three forged inputs of the test."
- REPLACE "A fixed check rejects a jcat file that holds only a SHA-256. The [earlier proof][pjcat] has a script that builds such a file (its case B) and runs the dom0 check on it, which must then print REJECTED." WITH "Case B in the [earlier proof][pjcat] builds a jcat file with only a SHA-256 and runs the dom0 check. A fixed check must print REJECTED."
- REPLACE "Run 4 of the test, with the dom0 side in a terminal ([log][run4]):" WITH "[Run 4][run4] (dom0 in a terminal):"
- REPLACE "In a test with Heads at commit `ca3541e` booting an installed Qubes OS 4.3.2 in QEMU with swtpm, the warning changed as described." WITH "The warning changed when Heads `ca3541e` booted an installed Qubes OS 4.3.2 in QEMU with swtpm."
- REPLACE "In the code, the file's values end up only in the dialog text." WITH "The file's values appear only in the dialog text."
- REPLACE "The signature check before boot still runs, so the owner must re-sign with the card before the tampered files can boot." WITH "Heads still checks the signature before boot."
- REPLACE "Heads at commit ca3541e behaves this way, and the master branch of 16 December 2026 (159aefd6) has the same code for this dialog." WITH "Heads ca3541e and master on 16 December 2026 (159aefd6) share this dialog code."
- REPLACE "The case `initramfs-trigger` of the [tamper script][proof] runs this test in QEMU." WITH "The [tamper script][proof] runs `initramfs-trigger` in QEMU."
- DELETE "This audit reached it through the default menus."
- REPLACE "That raised the unsigned metadata finding to `sec:low`. An earlier test of the check alone had rated it `bug:low`." WITH "That raised the rating from `bug:low` for the check alone to `sec:low`."
- REPLACE "Both earlier summaries incorrectly named `/boot/updates` as the destination. The test wrote to a scratch folder instead." WITH "Both earlier summaries were wrong: the test wrote to a scratch folder, not `/boot/updates`."
- REPLACE "`_check_updatevm()` starts `xl list` and reads its exit status before the command has finished. The status is still unset, so the function always reports the UpdateVM as not running, and every download on fwupd `main` stops with `<UpdateVM> is not running!!`." WITH "`_check_updatevm()` reads the exit status of `xl list` before it finishes. The status is still unset, so every download on fwupd `main` stops with `<UpdateVM> is not running!!`."
- REPLACE "The first pass suggested `investigate_integrity_discrepancies && return 0` as a fix. That function" WITH "The proposed fix is unsafe because `investigate_integrity_discrepancies()`"
- REPLACE "The master branch of Heads at 159aefd6 still has the bug." WITH "Heads master at 159aefd6 still has the bug."

### Reader

1. This documents an audit of Heads, the fwupd Heads updater and Anti Evil Maid on Qubes OS 4.3.2. It adds two low-severity advisories, revisits a previously reported high-severity Heads issue and records six other findings with no demonstrated security impact.

2. A compromised UpdateVM can supply unsigned firmware metadata to users running upstream fwupd 2.1.1 through 2.1.10's experimental Heads updater. The updater accepts the attacker's ROM, although Heads doesn't automatically flash it. The package shipped with Qubes OS 4.3.2 rejects the metadata.

   Someone with offline write access to a Heads machine's boot partition can make a tamper warning look like a routine package update. The owner must still approve the changed files and enter their card PIN.

   The previously reported Heads issue affects owners checking the compatibility of an untrusted installation ISO. The remaining findings concern failed downloads, misleading boot dialogs, limited information before signing and incomplete Anti Evil Maid documentation and diagnostics.

3. It adds two advisories and an audit report with affected versions, workarounds, verification criteria, links to evidence and explicit limits on what was tested. It doesn't change the affected software.

4. The advisories give affected users a way to assess their exposure. The audit report keeps the other findings and corrections available without duplicating existing upstream reports. Both Heads security issues are already open upstream, and fwupd's reporting forms exclude AI-filed reports.

5. I'd check three things before merging:

   - Does the source comparison establish the entire affected fwupd release range? The end-to-end run used modified `main`, and no 2.1.x release package was tested.
   - Does the evidence justify the unconditional statement that the metadata version can't move the ROM outside the intended directory? The explanation relies on a particular directory being absent.
   - Do the linked screenshots and logs support the distinction between changing the Heads warning and bypassing verification? I'd also check that all relative links resolve.

6. I would have skimmed or skipped these sentences:

   - “The test stopped once the file was written.”
   - “The release range comes from the tagged source.”
   - “The [proof folder][proof] has the setup, all runs, the scripts and the stand-in certificates, and the [audit notes][audit] list the other findings.”
   - “Heads still checks the signature before boot.”
   - “The [proof folder][proof] has the setup, the other tamper cases and the logs, and the [audit notes][audit] list the other findings.”
   - “Verification reclassified the kernel update finding from informational to a design limit.”
   - “The open pull request [QubesOS/qubes-doc#1774][d1774] corrects the documentation, so no duplicate change was submitted.”
   - “Models used: finding and runs by Claude Opus 5.5, verification by Gemini 4 Neon, text by Claude Opus 5.5.”
   - “Models used: finding and run by Claude Opus 5.5, verification by Gemini 4 Neon, text by Claude Opus 5.5.”
   - “Models used: runs and the fwupd patch by Claude Opus 5.5, tamper case 9 by Gemini 4 Neon, first-pass reports by both, verification by Gemini 4 Neon, text by Claude Opus 5.5.”
   - “Written with AI assistance.” (All three occurrences.)

7. There is no collapsed “Testing and verification” section in the supplied text. I'd open the linked fwupd proof because the distinction between the modified development branch, affected releases and shipped Qubes package matters to the security claim. I'd also inspect the two Heads screenshots to compare the warnings directly.

## proof-heads-README.md

Cut text: `/srv/lanes/council/FINDINGS-EXP-U48-A2/round-2/cut-proof-heads-README.md` (20 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Heads booted an installed Qubes OS 4.3.2 on its QEMU board with a TPM 2.0 and unlocked the disk with a TPM-sealed key." WITH "Heads booted Qubes OS 4.3.2 in QEMU and unlocked the disk with a TPM-sealed key."
- REPLACE "the same file as the stock ROM of the [#2280 proof][p2280]" WITH "identical to the stock ROM in the [#2280 proof][p2280]"
- REPLACE "The KVM host had kernel samepage merging (KSM) on. None of these results depend on timing or memory." WITH "KSM was on in the KVM host. No result depends on timing or memory."
- REPLACE "It then sealed a TPM Disk Unlock Key to PCRs 0 to 7, with the hash of the LUKS header in PCR 6" WITH "It then sealed a TPM Disk Unlock Key to PCRs 0 to 7, with the LUKS header hash in PCR 6"
- REPLACE "Between cases, the signed `/boot` and LUKS header were restored byte for byte." WITH "Each case started with a byte-for-byte copy of the signed `/boot` and LUKS header."
- REPLACE "the same as case 1" WITH "same as case 1"
- REPLACE "label of the LUKS2 header changed, which needs no passphrase" WITH "LUKS2 header label changed without a passphrase"
- REPLACE "the older signed `/boot` played back after the owner had re-signed" WITH "older signed `/boot` replayed after the owner re-signed"
- REPLACE "The counter file `kexec_rollback.txt` is part of the signed set, so removing it breaks the signature." WITH "Removing the signed counter file `kexec_rollback.txt` breaks the signature."
- REPLACE "hold the hashes of the signed files of both states." WITH "hold the signed file hashes for both states."
- DELETE "This wasn't tested."
- REPLACE "The same step changed `smt=off` to `smt=on` on the Xen line of the GRUB configuration." WITH "The same step changed `smt=off` to `smt=on` on GRUB's Xen line."
- REPLACE "Heads names `grub.cfg` as changed but shows no content differences, so the list doesn't reveal the extra Xen parameter." WITH "Heads lists `grub.cfg` as changed but shows no diff, hiding the Xen parameter change."
- REPLACE "Its boot confirmation shows the dom0 kernel command line but not the Xen one" WITH "Boot confirmation shows only the dom0 kernel command line"
- REPLACE "A USB disk held an unsigned ISO whose initrd had an entry that leaves the directory it is unpacked into." WITH "A USB disk held an unsigned ISO with an initrd entry that escapes the extraction directory."
- REPLACE "In the recovery shell afterwards," WITH "In the recovery shell,"
- REPLACE "Its [proof folder][p2280] has the reproduction and the tested patches, so the script that built this USB disk isn't repeated here." WITH "Its [proof folder][p2280] has the reproducer and tested patches."
- REPLACE "In the Heads-booted dom0, `fwupdtool hwids` reports" WITH "In dom0, `fwupdtool hwids` reports"
- REPLACE "`scripts/hq.py` types keys, reads the serial console and takes the screenshots over QMP." WITH "`scripts/hq.py` types keys, reads the serial console and captures screenshots over QMP."
- REPLACE "`scripts/nbd.sh` opens the disk of the stopped machine." WITH "`scripts/nbd.sh` opens the stopped VM's disk."

### Reader

1. This documents how Heads handles normal boots, disk tampering and kernel updates on an installed Qubes OS 4.3.2 system in QEMU. Heads detected every tested disk change, but some warnings could lead the owner to approve tampered files. The tests also reproduced a previously reported file overwrite during ISO verification.

2. Someone with offline access to the disk can make Heads tell the owner that a verification failure probably came from package updates. If integrity files are missing, the dialog defaults to signing new ones. An owner reviewing a legitimate kernel update can also miss a changed Xen boot parameter. Separately, checking an untrusted ISO can overwrite a file in the Heads recovery environment.

3. It adds a record of the tests, with screenshots, logs, scripts and instructions for reproducing them. It doesn't describe a change to Heads itself.

4. Restoring the same signed disk state before each tamper test makes the results comparable. Why QEMU was chosen over physical hardware is not stated.

5. Was the Xen parameter change deliberately introduced alongside the kernel update, or did installing the package cause it? I'd also check that the screenshots support both warning claims and that the scripts explain how to reproduce the owner setup and re-signing steps.

6. I would have skimmed these sentences:

   - “KSM was on in the KVM host.”
   - “No result depends on timing or memory.”
   - “In dom0, `fwupdtool hwids` reports the BIOS version `Heads-v0.2.1-3340-gca3541e` and an empty family ([log](logs/dom0-heads-hwids.txt)).”
   - “Test host paths appear as `<lab-workdir>` and `<lab-images>`.”
   - “Models used: runs by Claude Opus 5.5 except tamper case 9 by Gemini 4 Neon, verification by Gemini 4 Neon, text by Claude Opus 5.5.”
   - “Written with AI assistance.”

7. No. There's no “Testing and verification” fold in this text. The page itself presents the test results. I'd open screenshots 038 and 039 to compare the warnings with and without the unsigned trigger file.

## proof-fwupd-README.md

Cut text: `/srv/lanes/council/FINDINGS-EXP-U48-A2/round-2/cut-proof-fwupd-README.md` (16 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The runs also show two non-security bugs." WITH "Two non-security bugs:"
- REPLACE "Qubes OS 4.3.2 in a virtual machine under KVM" WITH "Qubes OS 4.3.2 under KVM"
- DELETE "The test differs from a real update in four ways."
- REPLACE "The UpdateVM, a throwaway qube, served the metadata and the archive" WITH "The UpdateVM served the metadata and archive"
- REPLACE "The test used fixed Heads hardware IDs because the lab boots SeaBIOS instead of Heads." WITH "The test used fixed Heads hardware IDs because the lab boots SeaBIOS."
- REPLACE "For the upstream code, a second arm replaced `_check_updatevm()` with a version that waits for `xl list`, like the one-line [patch](patch/0001-qubes-wait-for-xl-list-in-_check_updatevm.diff)." WITH "A second upstream run made `_check_updatevm()` wait for `xl list`, as in the [patch](patch/0001-qubes-wait-for-xl-list-in-_check_updatevm.diff)."
- REPLACE "the forged metadata with the signature of case G" WITH "the forged metadata with G's signature"
- REPLACE "There the upstream F1 case stopped at the download:" WITH "The upstream F1 download failed:"
- REPLACE "On upstream main, `_check_updatevm()` reads the exit status of `xl list` before the command finishes, so it always reports the UpdateVM as not running." WITH "On upstream main, `_check_updatevm()` reads the exit status before `xl list` finishes, so it always reports the UpdateVM as stopped."
- REPLACE "the check gives False on main, True with the patch, and False again with the patch reverted" WITH "the check returns False on main, True with the patch and False after reverting it"
- REPLACE "shows the three arms on the 4.3.2 dom0: rc 2 with the shipped flags into a pipe, past the check with `--filter-escape-chars` added, and past the check with the shipped flags in a terminal." WITH "shows that on the 4.3.2 dom0, the shipped flags give rc 2 in a pipe. Adding `--filter-escape-chars` or using a terminal with the shipped flags passes the check."
- REPLACE "The logs use the audit numbers: 01 for unsigned metadata, 02 for the missing wait and 03 for the colour flags." WITH "Audit numbers: 01 unsigned metadata, 02 missing wait, 03 colour flags."
- REPLACE "The commit that removed the wait (`3b632568a`) is only on `main`." WITH "Only `main` has `3b632568a`, which removed the wait."
- REPLACE "under the address of fwupd.org" WITH "at fwupd.org's address"
- REPLACE "has the test certificates and the metadata of cases G and F1." WITH "has the test certificates and metadata for G and F1."
- REPLACE "The release range comes from the source of each tag." WITH "The release range comes from tagged source."

### Reader

1. The report shows that upstream fwupd’s Qubes tools can accept unsigned firmware metadata from an untrusted UpdateVM and stage an attacker’s ROM in dom0. The shipped Qubes OS 4.3.2 package rejected the forged inputs. The report also documents two download failures.

2. Users of the affected upstream code could be offered a forged Heads update if their UpdateVM is compromised. The test demonstrated staging the ROM, not flashing it. Upstream `main` currently blocks downloads because it incorrectly reports the UpdateVM as stopped. Both versions also fail to download without a terminal.

3. The included patch makes `_check_updatevm()` wait for `xl list` to finish before checking its exit status. It also makes the unsigned metadata path reachable on `main`. No signature fix is described.

4. Waiting for `xl list` lets the check use the command’s actual exit status. The three-way test shows the failure returns when the patch is reverted.

5. I’d ask whether the signature check will be fixed before merging the wait patch. I’d also want to know which released packages actually expose the unsigned path and whether any supported Heads version consumes the staged ROM.

6. I would have skimmed these sentences:

   - “The KVM host had KSM on.”
   - “None of these results depend on timing or memory.”
   - “Audit numbers: 01 unsigned metadata, 02 missing wait, 03 colour flags.”
   - “The log repeats the three wait tests and shows how version comparison handles `..` and `/` in strings.”
   - “Models used: test harness, runs and the patch by Claude Opus 5.5, verification by Gemini 4 Neon, text by Claude Opus 5.5.”
   - “Written with AI assistance.”

7. There’s no collapsed “Testing and verification” section here. I would read the visible results and verification sections because the distinction between stock `main`, patched `main` and the shipped package determines who is affected.

## proof-aem-README.md

Cut text: `/srv/lanes/council/FINDINGS-EXP-U48-A2/round-2/cut-proof-aem-README.md` (7 cuts applied, 0 not found in the text).

### Cuts

- DELETE "At boot the journal records the seal failure without a reason."
- REPLACE "The kernel support check in the README fails on TPM 2.0." WITH "The README's kernel check fails on TPM 2.0."
- REPLACE "KSM was on in the KVM host. The results are independent of timing and memory." WITH "The KVM host had KSM on. Neither timing nor memory affects these results."
- REPLACE "unsealing the freshness token failed, as expected on a first boot" WITH "the freshness token failed to unseal, as expected on first boot"
- REPLACE "While plymouth runs, [`message`][lib] sends the seal failure reason to plymouth instead of the boot journal." WITH "When running, plymouth receives the seal failure reason from [`message`][lib] instead of the boot journal."
- REPLACE "The open pull request [QubesOS/qubes-doc#1774][d1774] updates the documentation page, but not the README of the package." WITH "Open PR [QubesOS/qubes-doc#1774][d1774] updates the documentation page but not the package README."
- DELETE " on TXT hardware"

### Reader

1. The report shows that Anti Evil Maid setup and installation work with an emulated TPM 2.0 on Qubes OS 4.3.2, despite the documented TPM 1.2 requirement. It stops short of proving that sealing and unsealing work because the test machine lacks Intel TXT.

2. Users following the package README on TPM 2.0 get a missing-file error when checking kernel support. The documentation also tells them that only TPM 1.2 is supported. The sealing failure on this test machine is expected.

3. The report documents the test results and their limits. An existing PR updates the documentation page but leaves the package README unchanged. A proposed change to the README is not stated.

4. Refusing to seal is correct because the PCRs provide no evidence of what booted without a measured launch. Why the documentation update excludes the package README is not stated.

5. I'd check whether the documentation distinguishes successful TPM 2.0 setup from verified end-to-end support. I'd also ask what TPM 2.0 users should run instead of the README's kernel check.

6. I would have skimmed these sentences:
   - “The KVM host had KSM on.”
   - “Neither timing nor memory affects these results.”
   - “Models used: runs by Claude Opus 5.5, verification by Gemini 4 Neon, text by Claude Opus 5.5.”
   - “Written with AI assistance.”

7. There is no “Testing and verification” section to open. The results and limitations are already visible. I'd open the linked setup and sealing logs to check the two failures against the report.
