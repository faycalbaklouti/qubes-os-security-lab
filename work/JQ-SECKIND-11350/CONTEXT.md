# Context for JQ-SECKIND-11350 (read with PLAN.md and BODIES-CURRENT.md)

## Constraints from the brief (not negotiable in this round)
- Edit in place through the API: change only the title tag ([bug:high] -> [sec:high]) and insert one paragraph per body. Never change an existing sentence (insert, don't rewrite); no new comments.
- Every claim in the inserted text must be visible in the item itself or on the page it links (qubes-description-quality D6 row 9a).
- The insertion is two or three sentences in the item's existing language: who the attacker is and what they control, which boundary is crossed, the precondition (users of the Arch community templates built since f077e5e) and what was shown (D4.1).
- Existing text that is outside the insertion is out of scope here even if it could be better; point it out as NON-BLOCKING if you must.

## Thread facts
- QubesOS/qubes-issues#11350 labels (all by andrewdavidwong, 2026-12-09 10:23 UTC): P: major, security, C: Arch Linux, needs diagnosis, affects-4.3, community template, pr submitted.
- marmarek, 2026-12-10, https://github.com/QubesOS/qubes-issues/issues/11350#issuecomment-7585578905 : "FYI community templates are not covered by security support, so there will be no QSB for this one. But (if correct) this definitely want fixing."
- Antiz96 (Arch Linux maintainer), 2026-12-10, #issuecomment-7583397382 (edited to "Disregard this comment", then followed up) and #issuecomment-7584528188: confirms that f077e5e drops the chroot path argument, so the key lands in the image; earlier wrote that a shared, ultimately trusted key "can theoretically be abused by a malicious actor to distribute / inject malicious packages signed from this key"; found the AI prose hard to follow.
- h01ger, #issuecomment-7583804006: objected to our 1-minute reply after Antiz96's long post. kpcyrd pointed to VOA (no secret keys). besendorf noted similar issues got a QSB.
- Nobody quoted any sentence of the three bodies. #83 has no comments or reviews; #712 only a codecov bot comment.

## Claim-to-evidence map (where each draft claim is visible)
- The key is in the public RPM: #11350 Brief summary "anyone can extract it from the public template RPM"; proof page "Attacker side, on another machine with only the public RPM: rpm2cpio | cpio ... copy of /etc/pacman.d/gnupg".
- pacman in the published R4.3 template on Qubes OS 4.3.2 installed a package signed with the copied key (SigLevel = Required): #11350 Actual behavior, second paragraph and its trace (rc=0); proof table row "pacman -S from a local repo (SigLevel = Required) signed with the key copied out of the RPM | installed (rc=0)".
- Built since f077e5e: #11350 Brief summary "Since f077e5e, template_archlinux/arch-chroot-lite calls setup_volatile_secret_key_dir without the chroot path ..., mounting the ramfs on the build host so pacman-key --init writes the key into the image"; #83 paragraph 2; #712 paragraph 2 ("The R4.2, R4.3 and devel Arch templates built since qubes-builder-archlinux f077e5e have the key"). #11350's release section names two checked builds (R4.3 202608190001, R4.2 202309141139) and says "Other published builds were not checked"; its proof says other builds "were checked from their unpacked images only".
- Stock 02f6d3b leaves the key in the image: #83 body block "[stock] ... leaked_secret_keys=1" and "Stock 02f6d3b leaves the master .key and a .rev revocation certificate on persistent disk"; #83 proof table.
- A signature made with the key in one AppVM verified in a sibling AppVM: #712 verification table row "Signature forged in an untrusted AppVM, checked in a sibling AppVM with pacman-key -v | Accepted (rc=0, Good signature ... [ultimate])"; #712 proof table.
- Installed templates keep the key until re-keyed: #11350 Actual behavior "Existing installed templates keep their key until re-keyed"; #712 paragraph 2 ("#83 fixes new builds only. It doesn't clean up templates, clones or StandaloneVMs that are already installed").
- Proof pages: #11350 https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c328f77f5bc8573f246f78cc259cf38d57744343/proofs/QubesOS__qubes-issues__11350/README.md ; #83 .../6f8cdece3143b2e908cd4374197cf65053374d99/proofs/QubesOS__qubes-builder-archlinux__83/README.md ; #712 .../2fae82546b84e4658b259ca82d71b945f1c06777/proofs/QubesOS__qubes-core-agent-linux__712/README.md (copies in PROOFS.md).
