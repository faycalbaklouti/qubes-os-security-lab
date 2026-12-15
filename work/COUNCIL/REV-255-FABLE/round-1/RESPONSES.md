# Responses to council round 1 (plan), REV-255-FABLE

Author: anthropic/claude-fable-5-2. Critics with a valid critique: ai-gateway/gemini/gemini-4-neon, anthropic/claude-opus-5-5, ai-gateway/gemini/gemini-4-carbon. openai/gpt-6.3-astra returned no critique (one status line, twice). The first run of this round ended after about 40 s with no critique from any critic; its files are in the lane dir under `council-logs/round-1.attempt1/`.

All three critics chose option B. The revised plan is `PLAN.md`; the judged text is `PLAN-round1.md`.

## gemini-4-neon

BLOCKING 1, LUKS command-line parsing.
- `luks.uuid=` and `luks.name=` without `rd.`: accepted. systemd-cryptsetup-generator parses the command line with `PROC_CMDLINE_STRIP_RD_PREFIX` (systemd v256 `src/cryptsetup/cryptsetup-generator.c:927`), so both spellings open a device in the initramfs. The hook now calls `getargs rd.luks.name luks.name` and `getargs rd.luks.uuid luks.uuid`.
- `rd.luks.name=` alone: already handled; `tests/hook-logic.log`, case "rd.luks.name alone".
- Partial UUIDs, upper-case hex, `keysource:`, `rd_LUKS_UUID`, `rd.luks.partuuid=`, `rd.luks.serial=`, and lower-casing or validating the UUID: rejected. In dom0's initramfs the generator creates the unit that opens a LUKS device, and it takes the device as `UUID=<value as written>` (`cryptsetup-generator.c:689`, `:894`), which systemd resolves to `/dev/disk/by-uuid/<value>`. A partial or upper-case value, a `keysource:` prefix and the dracut-only options name no such path, so they open no device there today and the hook cannot break a boot that works. The test plan boots the stock image with a partial and with an upper-case UUID to confirm this; if either opens the device, the hook will handle that form.
- `rd.luks=0`: rejected. With it no named LUKS device is opened, so a root inside one cannot boot with or without the hook, and a root outside the named devices is the limitation the plan already states. A switch for it would be a line for a case no dom0 has (qubes-code-quality C3.2, C3.3).
- White space or quotes in a mapping name: rejected. A command-line word cannot hold white space, and the generator reads the name with `%ms` (`cryptsetup-generator.c:782`).
- All-or-none validation with a warning: rejected as new machinery (C3.2).

BLOCKING 2, `else` on the compound `if`: accepted. The plan now spells out the nested form, which is what the code has: `if [[ $hostonly ]]; then if [[ -r ... ]]; then inst_simple -H ...; fi; else inst_hook ...; fi`.

BLOCKING 3, the untested claim about unencrypted installs, and the limitation: accepted. The claim is gone. The plan says that the hook writes nothing on such a command line and that the no-hostonly initramfs behaves as it does today. The commit message carries the limitation in one sentence, the PR body will too, and the reply asks marmarek whether he wants an explicit option for PVs outside LUKS.

BLOCKING 4, missing tests: accepted. The test plan now has boots with `rd.luks.name=` alone and with `rd.luks.uuid=`, with `luks.uuid=`, a LUKS1 container and a root VG on two LUKS devices, `lsinitrd` listings of both kinds of image and `rpm -qlp` of the package. For partial and upper-case UUIDs it boots the stock image (see above). `rd.luks=0` and `keysource:` get no boot, for the reasons above.

NON-BLOCKING, hook details.
- GPL header: rejected. None of the 10 files under `dracut/` has a licence or copyright line (`git grep -l -i -E 'license|copyright' -- dracut` prints nothing), and the guide's rule is "like their neighbours". #208 was about Python test files.
- POSIX `sh`: rejected. The module's neighbour hook `90qubes-pciback/qubes-pciback.sh` is `#!/bin/bash --` with bash syntax and runs in every dom0 image, so bash is the repository's idiom for a hook (C2.1). `tests/hook-logic.log` runs the hook sourced by `sh`, as `dracut-cmdline.sh` does.
- `unset` or a subshell: rejected. `export -p` writes exported variables only, the hook exports none, and `qubes-pciback.sh` leaves its variables set the same way. The hook never calls `exit`.
- `VERSION=1.1.1` line: rejected. `device_ids_read()` treats the line as optional and `device_ids_write()` parses a version only when one was read (`lib/device/device_id.c:1590`). The boot tests check it.
- Mode 0755, `inst_hook cmdline 30`, shellcheck: as proposed. shellcheck reports only SC2154 for dracut's own variables and SC1091 for the dracut-lib include.

NON-BLOCKING, title, commit metadata, 24-hour wait: accepted; see "Texts and timing" in the plan. The subject is `dracut: limit initramfs LVM to dom0's own devices` (49 characters).

NON-BLOCKING, D0 points on the plan's prose: accepted. The plan and the texts use "no-hostonly initramfs", "signed UKI" and "devices file" throughout, and the four quoted sentences are rewritten.

## claude-opus-5-5

1. The reply and marmarek's suggested mechanism: accepted. The plan no longer calls it a guess, and the reply puts the trade-off to him as a question.
2. Boots for `rd.luks.name=`, a two-PV root VG and one limitation layout: accepted; all three are in the test plan, and the PR will say what the limitation boot showed.
3. The claim about unencrypted installs: accepted, replaced by the sentence proposed.
4. The `lvm_scan` console line: accepted. It is in "Must keep working" as a known side effect, and the PR keeps its one-line note for both kinds of image.
5. The #999 sentence, #237/#85, and 109 bytes: accepted. The #999 remark is no longer used as evidence for the choice, one commit is justified as proposed, and the number is 119.
6. Commit subject and PR title: accepted, with the subject proposed.
7. The unified image was never booted under UEFI: accepted; the PR's verification paragraph will say so as its one untested item.
8. The two phrases: accepted. Neither is in the commit body; the plan uses the rewrites.

## gemini-4-carbon

BLOCKING 1, text, title and timing plan: accepted. The plan has a "Texts and timing" section: the hold until 2026-12-14T20:46Z, the title, the placement of each fact in the PR body (with the security grounds), the commit message and the reply.

BLOCKING 2, the fail-safe claim: accepted (neon, BLOCKING 3).

BLOCKING 3, parsing: answered under neon, BLOCKING 1. `rd.lvm.conf=0` as an escape option: not added. Whether the signed UKI needs an escape or an explicit device list for PVs outside LUKS is a design question for the maintainer (C6.3), and the reply asks it.

BLOCKING 4, tests: accepted. `rd.luks.name=` boots are in step 2 of the test plan. Step 3 builds the unified image with `/usr/lib/qubes/uki-generate` as the qubes-vmm-xen-unified spec does and boots its initramfs with the command line that `25_unified_xen_linux` passes. Step 4 runs CI's commands on the branch and checks the package with `rpm -qlp`, and step 3 with `rpm -V`.

NON-BLOCKING, `rd.hostonly=0` and a hook in every image, gated at boot: rejected. The other two critics chose the build-time split, which leaves hostonly images exactly as reviewed and puts no run-time condition in the hook. The plan records the cost: a hostonly image booted with `rd.hostonly=0` drops the copied file and behaves as stock.

NON-BLOCKING, shell discipline: answered under neon (bash kept, no `exit`, no `unset`).

NON-BLOCKING, the five trade-offs: accepted; the "Decision" section records each with the side taken.

NON-BLOCKING, D0 points on the plan's prose: accepted; the quoted sentences are rewritten or gone, and no lab vocabulary goes into public text.
