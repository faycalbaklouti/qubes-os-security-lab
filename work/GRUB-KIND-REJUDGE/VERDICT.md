# Verdict: GRUB multiboot ELF segment check (TrenchBoot/grub#49 and the grub-devel RFC patch)

Verdict: `bug:low`. The tag doesn't change. TrenchBoot/grub#49 keeps its current title, and no retitle item is queued.

Judged on 14 Dec 2026 by the priority judge lane GRUB-KIND-REJUDGE (Claude Opus 5.5). I didn't write the fix or the reports.

## Why it isn't `sec`

The fix stops a crafted Multiboot ELF from writing past its segment buffer while GRUB loads it. That is a real memory bug, and our boots showed it. A security issue under GRUB's own threat model also needs an attacker who crosses a boundary GRUB enforces. No such attacker exists here.

The four grounds:

| Ground | Finding |
|---|---|
| Attacker and what they control | Someone who can replace the kernel file that a `multiboot` or `multiboot2` line loads, or who can edit `grub.cfg` to point at their file. That means write access to `/boot` (root in the OS) or physical access to the disk. |
| Boundary | None. With UEFI Secure Boot, GRUB checks the whole file before the ELF parser sees it (see below), so an unsigned crafted ELF is refused. Without Secure Boot, GRUB doesn't defend against someone who can replace the kernel, because that person already chooses what code runs next. |
| Precondition | Secure Boot off (or a validly signed malicious image), plus write access to the boot files. |
| What was shown | Stock GRUB overwrites memory past the segment, then panics (`i386-pc` BIOS) or continues silently (`x86_64-efi` under OVMF without Secure Boot). Patched GRUB rejects the file with `invalid ELF segment size.` and normal kernels still boot. Secure Boot was never enabled in any run. |

## What the code says about Secure Boot (GRUB master, read 14 Dec)

- `grub-core/kern/efi/sb.c`: `shim_lock_verifier_init()` lists `GRUB_FILE_TYPE_MULTIBOOT_KERNEL` under "Files we check" with `GRUB_VERIFY_FLAGS_SINGLE_CHUNK`. Its write hook passes the whole file to shim (`shim_loader->load_image` or `shim_lock->verify`). An ELF has no Authenticode signature, so verification fails with `bad shim lock signature`.
- `grub-core/kern/lockdown.c`: under lockdown, `lockdown_verifier_init()` marks `GRUB_FILE_TYPE_MULTIBOOT_KERNEL` as `GRUB_VERIFY_FLAGS_DEFER_AUTH`. If no verifier authenticates the file, `grub_verifiers_open()` fails with "verification requested but nobody cares".
- `grub-core/kern/verifiers.c`: `grub_verifiers_open()` reads the whole file and runs the verifier's write hook before it returns a file handle. `grub_cmd_multiboot()` in `grub-core/loader/multiboot.c` calls `grub_file_open(argv[0], GRUB_FILE_TYPE_MULTIBOOT_KERNEL)` and only then calls the ELF loader. So the overflowing code in `multiboot_elfxx.c` is never reached with an unverified file.
- Fedora and RHEL, the downstream the GRUB maintainer works on, go further. Their patch 0216 "Make any of the loaders that link in efi mode honor secure boot" (Peter Jones, in qubes-grub2 too) skips registering `multiboot` and `multiboot2` entirely when Secure Boot is on.
- GPG (`check_signatures=enforce`) and appended-signature setups need a valid signature on the crafted file.

GRUB's SECURITY file puts every remaining path in its "not a CVE initially" list: physical access (item 1), a validly signed crafted binary (item 4) and features disabled by lockdown (item 8). Its item 2, small heap overruns, doesn't apply, because this overrun can be large. That doesn't matter while the loader is unreachable without a signature.

Measured boot doesn't change this either. GRUB's TPM verifier measures the kernel file when it is opened, before parsing. A crafted file therefore shows up in the PCR, and secrets sealed to the good value stay sealed. In TrenchBoot's DRTM flow, GRUB runs before the dynamic launch and is outside the measured code by design.

## The maintainer's message

Leo Sandoval asked us to follow GRUB's SECURITY guide for "this type of issue" and to open a merge request. That is strong evidence that he wants loader memory bugs triaged privately first. It is not a rating: he didn't say the bug crosses a Secure Boot boundary, and the guide he pointed to lists our only reachable paths as non-CVE. A maintainer's `security` label on a public item would need a written reason to tag below it. There is no such label here, only a process request. If GRUB's security team rates it a vulnerability later (a CVE or an advisory), this verdict should be re-judged on what they show.

## Priority

Low. Exploiting it needs write access to the boot files with Secure Boot off, which already gives full control of the next stage. Nobody has reported it in practice, and it isn't Qubes code. The memory bug is real and the fix is worth merging as hardening.

## What was not shown

- No run with UEFI Secure Boot enabled (shim plus signed GRUB), so the refusal under Secure Boot comes from reading the code, not from a boot.
- No ELF64 Multiboot image was booted. The `p_filesz > p_memsz` check covers ELF64 through the same template, but only ELF32 was booted.
- No DRTM hardware run (TXT or SKINIT) for the TrenchBoot branches.
- No code execution or Secure Boot bypass was attempted or shown. None is claimed.

## Titles

- TrenchBoot/grub#49 keeps its current title: `Multiboot ELF loader lacks p_filesz <= p_memsz and 32-bit end-wrap checks; inverted TPM ternary in slaunch slrt.c [bug:low]`. Its body already says why it's low ("with Secure Boot the image is verified before parsing"), which the code confirms.
- Nothing else of ours with a title tag names this fix. `docs/submissions.md` lists only #49 for GRUB or multiboot. The two grub-devel mails are `[RFC PATCH]` subjects without a tag.
- If a GitLab merge request is opened on gnu-grub/grub as Leo asked, it carries the same tag: `loader/multiboot_elfxx: Reject p_filesz > p_memsz and wrapping segments [bug:low]`.
- The Xen cmdline patch in the same series stays `bug:low` too. It needs an allocation failure that the guest command line can't cause, and GRUB runs inside the guest whose command line it parses.
