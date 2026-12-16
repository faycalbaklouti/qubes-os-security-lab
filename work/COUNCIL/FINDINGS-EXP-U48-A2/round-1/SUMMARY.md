# Council FINDINGS-EXP-U48-A2, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 24 cuts applied, 0 not found | - | - | 37 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 41 s |
| cut proof-heads-README.md: openai/gpt-6.3-astra | 16 cuts applied, 0 not found | - | - | 29 s |
| reader proof-heads-README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |
| cut proof-fwupd-README.md: openai/gpt-6.3-astra | 19 cuts applied, 0 not found | - | - | 32 s |
| reader proof-fwupd-README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |
| cut proof-aem-README.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 30 s |
| reader proof-aem-README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U48-A2/round-1/cut-docs.patch` (24 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The release range comes from the source of each release tag." WITH "The release range comes from the tagged source."
- REPLACE "The main branch of fwupd has a separate bug that stops every download before it starts (see the [audit notes][audit])." WITH "A separate bug on fwupd `main` prevents all downloads ([audit notes][audit])."
- REPLACE "To see which check dom0 has, run this in dom0:" WITH "Check in dom0:"
- DELETE "Qubes OS 4.3.2 isn't affected."
- REPLACE "The decisive lines of the F1 run:" WITH "F1 output:"
- REPLACE "See the [audit notes][audit] for the other findings of this audit." WITH "See the [audit notes][audit] for other findings."
- REPLACE "What changes is the advice: the owner reads that a package update probably caused the mismatch and that the checksums need updating." WITH "Heads suggests a package update caused the mismatch and tells the owner to update the checksums."
- DELETE "The change is easy to make, because `/boot` isn't encrypted."
- REPLACE "The verification found no way to run commands through the file: its values only end up in the dialog text." WITH "The file's values appeared only in the dialog. Testing found no way to run commands through it."
- DELETE "The master branch of Heads at 159aefd6 still has the package-trigger text."
- REPLACE "This tracker sent nothing upstream, because the issue is already known there." WITH "No duplicate report was filed."
- REPLACE "The same tampered initramfs without and with the unsigned trigger file (full-screen captures of the virtual machine display):" WITH "Full VM screenshots of the same tampered initramfs, without and with the unsigned trigger file:"
- REPLACE "The serial console printed the dialog of the second case (line 13123 of the [serial log][log]):" WITH "Second dialog ([serial log][log], line 13123):"
- DELETE "Two low-rated security issues have advisories."
- DELETE "Findings without security impact stay in this tracker."
- REPLACE "confirmed; verification corrected the release range and raised the rating" WITH "confirmed"
- REPLACE "confirmed; the suggested fix of the first pass is unsafe" WITH "confirmed; proposed fix unsafe"
- REPLACE "Both earlier summaries said the forged ROM was written to `/boot/updates`. The test had pointed that path at a scratch folder, and these pages say so." WITH "Both earlier summaries incorrectly named `/boot/updates` as the destination. The test wrote to a scratch folder instead."
- REPLACE "The first pass rated the kernel update item as information only. Verification judged it a design limit." WITH "Verification reclassified the kernel update finding from informational to a design limit."
- REPLACE "The menu loop calls the investigation and doesn't check `/boot` again afterwards." WITH "The menu loop doesn't recheck `/boot` after the investigation."
- REPLACE "The owner then has to leave the dialog once more, which is confusing but not unsafe." WITH "The owner must dismiss it again. This is confusing but safe."
- REPLACE "The documentation page and the README say that Anti Evil Maid needs a TPM 1.2." WITH "Both the documentation and README require TPM 1.2 for Anti Evil Maid."
- REPLACE "The open pull request [QubesOS/qubes-doc#1774][d1774] corrects the documentation page, so this tracker added nothing there." WITH "The open [QubesOS/qubes-doc#1774][d1774] corrects the documentation, so no duplicate change was submitted."
- DELETE "Two small problems remain in `qubes-antievilmaid`."

### Reader

1. **What is this about?**

   This documents an audit of Heads, the fwupd Heads updater and Anti Evil Maid on Qubes OS 4.3.2. It adds two low-priority security advisories, confirms a previously reported high-priority Heads issue and records six other findings.

2. **What goes wrong today, and for whom?**

   - Users running upstream fwupd's experimental Heads updater can have an attacker-controlled ROM staged in dom0 by a compromised UpdateVM. The package shipped with Qubes OS 4.3.2 rejects the forged metadata. No firmware flashing was demonstrated.
   - Heads users whose boot partition was modified offline can see a misleading package-update notice instead of the usual compromise warning. The integrity check still works, but the owner might approve the tampered files.
   - The audit also covers an existing ISO verification vulnerability, failed downloads, misleading Heads dialogs and problems with the Anti Evil Maid documentation and diagnostics.

3. **What does the change do?**

   It adds two advisories and an audit report with affected versions, workarounds, verification instructions, links to evidence and explicit testing limits. It doesn't change the affected software.

4. **Why this approach?**

   The two Heads security issues already have upstream reports, and fwupd's reporting forms exclude AI-filed reports. The tracker gives users the findings and evidence without duplicating those reports. The rationale for splitting these particular findings into separate advisories is implicit.

5. **What would you check or ask before merging?**

   - Does the evidence support the entire fwupd release range? The live test used a modified development build, while the release assessment comes from source inspection.
   - Can the opening paragraph of the audit make the rollback result unambiguous? “An older signed `/boot` played back” sounds like a successful rollback, although the later section says the TPM stopped it.
   - Is “Six findings have no security impact” stronger than the evidence supports? I'd distinguish an absence of demonstrated impact from proof that none exists.
   - Does the unconditional claim about the ROM destination follow from the conditional test result described immediately afterward?
   - Do the linked logs, screenshots and proof pages resolve and support the stated conclusions, particularly the distinction between staging a ROM and flashing one?

6. **Which sentences did I skim or would I have skipped?**

   These mostly repeat information already established elsewhere:

   > The release range comes from the tagged source.

   > The test stopped once the file was written.

   > The [proof folder][proof] has the setup, all runs, the scripts and the stand-in certificates.

   > See the [audit notes][audit] for other findings.

   > No duplicate report was filed.

   > The [proof folder][proof] has the setup, the other tamper cases and the logs.

   > See the [audit notes][audit] for the other findings of this audit.

   > Nothing new went upstream.

   > Verification reclassified the kernel update finding from informational to a design limit.

   > The owner must dismiss it again.

   > This is confusing but safe.

   > Written with AI assistance.

   I also skimmed the model attribution lines and the repeated explanation of why the proposed fix for the stale Heads dialog was unsafe.

7. **Would I open “Testing and verification”?**

   Yes, particularly to check the modified fwupd build, the scratch destination and the actual warning dialogs. There is no collapsed “Testing and verification” section in the supplied text. The evidence is already visible under “Evidence,” “How,” “Checked and found clean” and “Not tested.”

## proof-heads-README.md

Cut text: `/srv/lanes/council/FINDINGS-EXP-U48-A2/round-1/cut-proof-heads-README.md` (16 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Heads, built for its QEMU board with a TPM 2.0, booted an installed Qubes OS 4.3.2 and unlocked the disk with a key sealed in the TPM." WITH "On its QEMU board with TPM 2.0, Heads booted an installed Qubes OS 4.3.2 and unlocked the disk with a TPM-sealed key."
- REPLACE "Every offline change to `/boot` stopped the boot with a warning, and so did a changed LUKS header and an older signed `/boot` played back." WITH "Heads stopped boot with a warning for every offline `/boot` change, a changed LUKS header and a replayed older signed `/boot`."
- REPLACE "These runs used Heads at commit `ca3541e` and belong to the audit of 14 December 2026. Its [notes page][audit] lists every finding and what happened to it." WITH "The [14 December 2026 audit notes][audit] list every finding and its outcome."
- REPLACE "Two screenshots of this setup aren't published because they show the test PINs and the TOTP QR code." WITH "Two unpublished screenshots show the test PINs and TOTP QR code."
- REPLACE "Each case changed the disk of the stopped virtual machine, as someone holding the disk would." WITH "Each case simulated physical disk access with the VM stopped."
- REPLACE "Before the next case, the signed `/boot` and the LUKS header were restored byte for byte." WITH "Between cases, the signed `/boot` and LUKS header were restored byte for byte."
- REPLACE "The TOTP code stayed valid in every case because the firmware never changed." WITH "TOTP stayed valid throughout because the firmware never changed."
- REPLACE "In case 9 Heads checked the rollback counter although the board sets `CONFIG_BOOT_REQ_ROLLBACK=n`." WITH "In case 9 Heads checked the rollback counter despite `CONFIG_BOOT_REQ_ROLLBACK=n`."
- REPLACE "On hardware with a stored boot device, Heads would mount a second disk only if it took over that device name. That wasn't tested." WITH "With a stored boot device, the second disk would need to take its name. This wasn't tested."
- REPLACE "A kernel update alone changes the same files, so the list doesn't reveal the extra change. Heads shows no content differences." WITH "A kernel update alone changes the same files. Heads lists no content differences, so the extra change is hidden."
- REPLACE "Signing succeeded, as lines 22069 to 22083 show." WITH "Signing succeeded (lines 22069 to 22083)."
- REPLACE "A fraction of a second later Heads redrew the old Boot Hash Mismatch dialog with the same seven files" WITH "Less than a second later Heads redrew the Boot Hash Mismatch dialog with the same seven files"
- REPLACE "The run shows the overwrite only. It didn't try a flash write afterwards." WITH "The run showed only the overwrite."
- REPLACE "Its [proof folder][p2280] has the reproduction and the tested patches, so the script that built this USB disk isn't repeated here." WITH "Its [proof folder][p2280] contains the reproduction and tested patches."
- REPLACE "The scripts use the paths of the test host, shown here as `<lab-workdir>` and `<lab-images>`." WITH "Test host paths appear as `<lab-workdir>` and `<lab-images>`."
- REPLACE "serial console of every Heads boot of these runs, with debug output (29,668 lines)" WITH "serial console and debug output from every Heads boot (29,668 lines)"

### Reader

1. This documents how Heads booted an installed Qubes OS 4.3.2 in QEMU with a TPM-sealed disk key. It shows which disk changes Heads detected, where its warnings could mislead the owner, and how checking an unsigned ISO overwrote a file in Heads.

2. Owners can mistake tampering for a routine package update or accept the highlighted option to sign an unverified `/boot`. During a genuine kernel update, they can also sign an unexpected Xen configuration change without seeing it. Checking a crafted unsigned ISO can overwrite a system script before the ISO boots.

3. The change documents the tests, their results and their limits, with screenshots, logs and reproduction scripts. It links to the separate ISO bug report and tested patches. No change to Heads itself is described.

4. The virtual machine lets the reviewer compare normal boots with individual disk changes from the same signed state. Why this particular virtual board was chosen is not stated.

5. I'd check the evidence for “A kernel update alone changes the same files.” Is there a separate run without the Xen change? I'd also ask whether the reproduction instructions cover cases 8 and 9, since the listed tamper script options stop at the LUKS label change.

6. I would have skimmed these sentences on the first pass:

   - “The 14 December 2026 audit notes list every finding and its outcome.”
   - “The KVM host had kernel samepage merging (KSM) on.”
   - “None of these results depend on timing or memory.”
   - “Two unpublished screenshots show the test PINs and TOTP QR code.”
   - “The fwupd Heads updater reads this output.”
   - “The fwupd runs used a fixed copy of such output because that lab boots SeaBIOS.”
   - “Test host paths appear as `<lab-workdir>` and `<lab-images>`.”
   - “Models used: runs by Claude Opus 5.5 except tamper case 9 by Gemini 4 Neon, verification by Gemini 4 Neon, text by Claude Opus 5.5.”
   - “Written with AI assistance.”

7. There is no collapsed “Testing and verification” section here. The README is itself the test record. I'd open the screenshots for cases 5 and 5b side by side to see exactly how the warning changed.

## proof-fwupd-README.md

Cut text: `/srv/lanes/council/FINDINGS-EXP-U48-A2/round-1/cut-proof-fwupd-README.md` (19 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Upstream fwupd's Qubes tools accepted forged firmware metadata that had only a SHA-256 checksum and no signature." WITH "Upstream fwupd's Qubes tools accepted forged firmware metadata with only a SHA-256 checksum and no signature."
- REPLACE "dom0 then wrote the attacker's ROM into the folder that stood in for `/boot/updates` and offered to restart for the update." WITH "dom0 wrote the attacker's ROM to a stand-in for `/boot/updates` and offered to restart for the update."
- REPLACE "The same runs show two bugs without security impact." WITH "The runs also show two non-security bugs."
- REPLACE "The download step of both versions fails when its output isn't a terminal." WITH "Both versions fail to download when output isn't a terminal."
- REPLACE "[Advisory 08][adv08] describes the security issue, and the [audit notes][audit] describe the two bugs." WITH "[Advisory 08][adv08] covers the security issue, the [audit notes][audit] the two bugs."
- REPLACE "The test differs from a real update in four ways, all set in [`scripts/run_case.py`](scripts/run_case.py)." WITH "[`scripts/run_case.py`](scripts/run_case.py) makes four changes to a real update."
- REPLACE "A test CA took the place of the LVFS CA, except in one extra run with dom0's real `/etc/pki/fwupd`." WITH "A test CA replaced the LVFS CA, except in one extra run with dom0's real `/etc/pki/fwupd`."
- REPLACE "The Heads hardware IDs came from a fixed text, because this lab boots SeaBIOS and not Heads." WITH "The test used fixed Heads hardware IDs because the lab boots SeaBIOS instead of Heads."
- DELETE "Without it upstream `main` refuses every download, as the table shows."
- REPLACE "Run 4 ([`logs/matrix-run4.log`](logs/matrix-run4.log)) ran the dom0 side in a terminal." WITH "Run 4 ([`logs/matrix-run4.log`](logs/matrix-run4.log)) used a terminal in dom0."
- REPLACE "The decisive lines of the F1 run with the wait (lines 180 to 195):" WITH "F1 with the wait (lines 180 to 195):"
- REPLACE "The shipped package refused even case G in run 2 (`unsuitable certificate purpose`), so run 2 doesn't count for the signature results." WITH "The shipped package rejected even G (`unsuitable certificate purpose`), so run 2 is excluded from the signature results."
- REPLACE "On upstream main, `_check_updatevm()` reads the exit status of `xl list` before the command has finished. So it always reports the UpdateVM as not running." WITH "On upstream main, `_check_updatevm()` reads the exit status of `xl list` before it finishes, so it always reports the UpdateVM as stopped."
- REPLACE "`qvm-run` accepts coloured output only with that filter, which it turns on by itself when its output is a terminal." WITH "`qvm-run` requires that filter for coloured output and enables it automatically on a terminal."
- REPLACE "These logs number the findings as the audit did: 01 is the unsigned metadata, 02 the missing wait and 03 the colour flags." WITH "The logs use the audit numbers: 01 for unsigned metadata, 02 for the missing wait and 03 for the colour flags."
- REPLACE "The log also has the same three arms for the wait and shows how the version comparison treats strings with `..` and `/`." WITH "The log repeats the three wait tests and shows how version comparison handles `..` and `/` in strings."
- REPLACE "The log also has the same three `qvm-run` arms." WITH "The log repeats the three `qvm-run` tests."
- REPLACE "`scripts/run_case.py` runs the `update-heads` code of either version in dom0 against that case and reports what landed in the scratch folder." WITH "`scripts/run_case.py` runs either version of `update-heads` in dom0 against that case and reports what reached the scratch folder."
- REPLACE "Real LVFS metadata. On 16 December 2026 neither the stable nor the testing metadata of LVFS had a Heads component." WITH "Real LVFS metadata. Neither stable nor testing metadata had a Heads component on 16 December 2026."

### Reader

1. This is a test of whether an untrusted UpdateVM can supply unsigned firmware metadata to `update-heads`. The upstream code accepted the forged update once a separate download bug was fixed. The package shipped with Qubes OS 4.3.2 rejected all three forgeries.

2. Users of the upstream Qubes tools could have an attacker-controlled ROM staged in dom0 if their UpdateVM is compromised. The test didn't demonstrate a firmware flash. Unmodified upstream `main` also fails every download, and both versions fail when output isn't a terminal.

3. The one-line patch waits for `xl list` to finish before checking whether the UpdateVM is running. No fix for signature verification or non-terminal downloads is described.

4. Reading the exit status before `xl list` finishes incorrectly reports the UpdateVM as stopped. Waiting also lets the test reach the metadata verification step.

5. I'd ask whether the wait patch should ship before the signature check is fixed. I'd also want to know which released packages users can actually install that exhibit the security issue, and whether any supported Heads version consumes the staged ROM. The release-tag inspection alone doesn't establish either.

6. I would have skimmed or skipped these sentences:

   - “The KVM host had KSM on.”
   - “None of these results depend on timing or memory.”
   - “The logs use the audit numbers: 01 for unsigned metadata, 02 for the missing wait and 03 for the colour flags.”
   - “The log repeats the three wait tests and shows how version comparison handles `..` and `/` in strings.”
   - “The log repeats the three `qvm-run` tests.”
   - “Models used: test harness, runs and the patch by Claude Opus 5.5, verification by Gemini 4 Neon, text by Claude Opus 5.5.”
   - “Written with AI assistance.”

7. Yes, if there were a collapsed “Testing and verification” section. I'd want to distinguish what happened on unmodified upstream code from what happened after the wait patch. The supplied page already shows that distinction in its results table, and I don't see a collapsed section with that title.

## proof-aem-README.md

Cut text: `/srv/lanes/council/FINDINGS-EXP-U48-A2/round-1/cut-proof-aem-README.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The Qubes OS 4.3.2 Anti Evil Maid packages set up a TPM 2.0 and installed without errors, although the documentation says that only TPM 1.2 works." WITH "TPM 2.0 setup and installation succeeded despite the documented TPM 1.2 requirement."
- REPLACE "Without Intel TXT, tboot fell back to a boot without a measured launch, and `anti-evil-maid-seal` refused to seal because PCRs 17 to 19 were never extended." WITH "Without Intel TXT, tboot skipped the measured launch. `anti-evil-maid-seal` refused to seal because PCRs 17 to 19 were never extended."
- REPLACE "At boot the journal records only that the seal service failed, not why." WITH "At boot the journal records the seal failure without a reason."
- REPLACE "The README step that checks kernel support for the TPM fails on a TPM 2.0." WITH "The README's kernel support check fails on TPM 2.0."
- REPLACE "These runs belong to the audit of 14 December 2026. Its [notes page][audit] has the findings." WITH "See the [14 December 2026 audit findings][audit]."
- REPLACE "The KVM host had KSM on. None of these results depend on timing or memory." WITH "KSM was on in the KVM host. The results are independent of timing and memory."
- REPLACE "Refusing to seal is the right result here: without a measured launch, PCRs 17 to 19 say nothing about what booted." WITH "Refusing to seal is correct: without a measured launch, PCRs 17 to 19 say nothing about what booted."
- REPLACE "The seal script prints its reason with `message`, which goes to plymouth while plymouth runs ([`anti-evil-maid-lib`][lib]), so the reason never reaches the journal during boot." WITH "While plymouth runs, [`message`][lib] sends the seal failure reason to plymouth instead of the boot journal."
- REPLACE "The open pull request [QubesOS/qubes-doc#1774][d1774] already changes the documentation page." WITH "Open PR [QubesOS/qubes-doc#1774][d1774] updates the documentation page."
- REPLACE "A real Intel TXT launch with an SINIT ACM, which needs hardware with TXT." WITH "A real Intel TXT launch with an SINIT ACM on TXT hardware."
- REPLACE "Unsealing after a successful seal, because the seal can't succeed without a measured launch." WITH "Unsealing after a successful seal, which requires a measured launch."

### Reader

1. The report shows how far Anti Evil Maid gets on Qubes OS 4.3.2 with an emulated TPM 2.0 and no Intel TXT. Setup and installation succeed, but sealing correctly fails because the machine never performed a measured launch.

2. Users following the TPM 1.2 instructions on TPM 2.0 encounter a missing file during the kernel support check. On the tested machine without TXT, users also get a boot journal entry that says sealing failed without explaining why.

3. The report documents the test results and links the logs and screenshot. It mentions a separate documentation PR but doesn't state exactly what that PR changes. No software fix is described.

4. The report explains why refusing to seal is correct: without a measured launch, the PCR values cannot establish what booted. Why the authors chose this particular test environment is not stated.

5. I'd check whether the documentation distinguishes successful TPM 2.0 setup from verified end-to-end support. I'd also ask whether the separate documentation PR replaces the failing kernel support check and whether the missing journal diagnostic is tracked.

6. I skimmed these sentences:
   - “See the [14 December 2026 audit findings][audit].”
   - “KSM was on in the KVM host.”
   - “The results are independent of timing and memory.”
   - “Models used: runs by Claude Opus 5.5, verification by Gemini 4 Neon, text by Claude Opus 5.5.”
   - “Written with AI assistance.”

7. There is no “Testing and verification” fold in the rendered text. The results and limitations are already visible. I'd open the boot and manual sealing logs to compare the diagnostics.
