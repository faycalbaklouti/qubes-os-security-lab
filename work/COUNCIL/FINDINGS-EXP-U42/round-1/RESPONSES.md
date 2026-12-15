# Responses to council FINDINGS-EXP-U42, round 1 (prose)

Round 1 was incomplete: only anthropic/claude-opus-5-5 returned a critique (gpt-6.3-astra, gemini-4-neon and gemini-4-carbon failed or refused). Every point of that critique is answered below. The revision was made on 14 December 2026 (21:54 to 22:00 UTC, by the lane running on Claude Fable 5.2 and, after a refusal fallback, Claude Opus 5.5) and finished on 15 December by the same lane on Claude Fable 5.1. Round 2 runs on the revised text.

Outcome key: fixed (changed in the page named), rejected (with the reason and its evidence).

## BLOCKING

1. Finding 1 "takes nothing away" contradicts its own evidence (runs 15C-1a and 15C-1b refuse the qube's stick). Fixed. The Boundary row of the efi-stub README now reads "Qube to dom0, but only for a qube that knows the UUID ... A person at the keyboard loses nothing on a default install, because `/boot` and the ESP are unencrypted and there is no GRUB password." The "takes nothing away" sentences are gone. "Check your own system" now says: "Against a qube that controls a USB stick, such as sys-usb, it helps on every UEFI install, the default one included: runs 15C-1a and 15C-1b show GRUB refusing such a stick. Without the option, only the random UUID keeps the stick from supplying the boot menu." The audit notes, section "1. GRUB stub", say the same in two sentences. The lead of the README says "A qube that controls a USB stick would also need the UUID".

2. The `pecheck` caller claim rested on one grep. Fixed, with new evidence instead of the narrower wording. A caller search over the default branches of 204 repositories (123 QubesOS, plus QubesOS-contrib, Whonix and Kicksecure) was run and published: `scripts/pecheck-callers.sh`, `logs/pecheck-callers.log` ("repositories searched: 204, with a match: 1", the match being qubes-pecheck itself). The pecheck README lead and the audit notes now say "Of the 204 repositories searched on their default branches ... only `qubes-pecheck` itself names the tool, so nothing in them calls it yet" and "Other callers weren't searched for."

3. Finding 2's outcome was wrong in the audit notes (emergency shell happens only from the ESP). Fixed. The notes now say: "From `/boot`, Xen stops in its loader. Copied to the ESP, Xen boots and dom0 ends in the emergency shell." The grub-chainload README lead says the same ("Started from `/boot`, Xen stops in its EFI loader. Started from the ESP, Xen boots but dom0 gets no command line and ends in the emergency shell"), which matches `wave6.log:176` (`RESULT XEN_EFI_NO_FS`, run 16A) and the 16B screenshot.

## NON-BLOCKING

4. "upstream GRUB behaviour: patch 0361" is wrong. Fixed: "That is how patch 0361 works, a Red Hat patch that the Qubes GRUB package carries. Its message says the stricter first version broke RAID setups (section A6 ...)".

5. "hardening regression" with no earlier ISO checked. Fixed: "This is a missing hardening option, not a security issue under the Qubes threat model."

6. "byte for byte ... down to the blank line" against four-line code. Fixed. The page now quotes the file, says "its four lines are the ones that code writes", and marks the blank line as inference: "The empty line is probably the newline at the end of the `grub2-mkrelpath` output, which the code inserts as it is. With it, the lines add up to 144 bytes, the size of the file."

7. "makes GRUB read address 0" stated as fact. Fixed: "Its message says the search code can possibly dereference a NULL pointer when it reads the UUID of a partition." and "OVMF doesn't trap a NULL access by default, so these runs neither confirm nor rule out a boot failure on firmware that does."

8. Precondition row "a disk that the firmware lists before the internal one". Fixed: "a prepared disk that GRUB finds before the internal one (always the case under OVMF here)".

9. Lead opens with a frame. Fixed: "A second disk can supply the boot menu of a UEFI install made from the R4.3.2 ISO."

10. Tangled CVE-2023-4001 clause. Fixed: "CVE-2023-4001 gets around such a password with a USB disk, and the option closes that path."

11. "went through everything between the firmware and dom0". Fixed: "checked the boot path from the firmware to dom0".

12. "Statements narrowed while writing these pages" reads like an editing diary. Fixed: the section is "Claims the logs don't support", opens with "The working notes of the audit made these claims. These pages don't:", and the row about the verifier's failed read is dropped (the install folder's "Source check" section records that read).

13. generate-boot-img lead states a computed size as measured. Fixed: "smaller than a package-built image would be (about 282 MB, a sum of measured parts explained below)".

14. grub-chainload "no installed system is affected today". Fixed: "so a default install isn't affected", with the two checked systems named in Setup (`logs/package-not-installed.log`).

15. custom-dir "installers since R4.1". Fixed: "The R4.3.2 installer makes a firmware entry for GRUB, not for `xen.efi`" with a link to the install folder (patch `0020`, section A3b).

16. Install README `systemd-boot-update.service` enabled state unchecked. Fixed: "So that unit would fail at boot while such files are present, if it is enabled. Neither its state nor a boot with it was checked." The audit notes' "Claims the logs don't support" table carries the same correction.

17. e820 "re-sorts the map". Fixed: "although each swap changes the map".

18. pecheck "(branch `for-review`)" in no log. Fixed with evidence rather than dropped: the caller search log records `qubes-pecheck.git for-review fce643c` (line 130), and the Setup row cites it.

19. pecheck garbled sentence. Fixed: "All seven hand-made mutations of real EFI binaries pass, and a prototype with stricter checks rejects the four with a bad layout or size."

20. r4.3.2-dom0 false contrast. Fixed: "This one uses a dom0 installed from the ISO instead of Fedora 41."

21. pesign first sentence repeats the title. Fixed: the page opens with the mechanism ("`rpc/qubesbuilder.PESign` in `qubes-builderv2` is meant to refuse input of 100 MiB or more, but it reads the input with `head --bytes=100MB`...").

22. W12 possessive chains on programs. Fixed on every page: "takes the command lines of Xen and dom0", "The boot loader step of the installer", "the stub of the GRUB package", "the fallback of the script", and the rest; the remaining `'s` are on persons or qubes ("the stick's `grub.cfg`" kept where the stick is the topic, one per sentence).

## CHOICE

23. Name the preferred fix for finding 1 and say whether `gen_grub_cfgstub` exists in 2.06-8. Fixed. The efi-stub README's "Not tested" item now reads: "The installer could add `--root-dev-only` to its stub, or stop writing one and leave the stub to the GRUB package, as upstream anaconda now does. Both are changes to the Qubes patches for the installer. The second looks like the better fit, because the GRUB package owns the stub and added the option on purpose. Following upstream exactly also needs a `gen_grub_cfgstub` script, which the Qubes GRUB package doesn't ship." That last point was checked (section A10 of the source check: no such script in qubes-grub2 at 2.06-8), so the page states it rather than flagging it as unchecked.

## Diff size

`git diff --shortstat` of the Markdown files before the round-1 revision (docs-prose.patch of 14 Dec 20:39): 16 files, 1,146 insertions, 1 deletion. After the revision (docs-prose.patch of 15 Dec): 16 files, 1,165 insertions, 1 deletion. The net 19 added lines come from the rewrites above (for example the quoted ISO digest lines on the install page, the three-column run table on the efi-stub page, and the caller-search references on the pecheck page). No claim was added beyond the answers above; the table of claims the logs don't support lost one row.
