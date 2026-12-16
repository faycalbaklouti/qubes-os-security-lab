# qubes-antievilmaid#49: end-to-end test in a TPM 2.0 VM (16 Dec 2026)

This page tests the revised branch of [QubesOS/qubes-antievilmaid#49](https://github.com/QubesOS/qubes-antievilmaid/pull/49)
(three commits, head `f5cca706`, tree `0ff15432`) against the signed stock package. The same steps ran on both packages.
Only the package changed between the runs.

## What ran

A throwaway Fedora 41 VM set up like a Qubes dom0 for AEM: root on LUKS2 (`luksroot.log`), a TPM 2.0 from `swtpm`
and two USB sticks. The real `anti-evil-maid-tpm-setup` ran there, as did `anti-evil-maid-install`. The dracut module
ran `anti-evil-maid-unseal` in the initramfs at each boot, and `anti-evil-maid-seal` ran as the boot service and by hand.

| Package | Where it came from |
|---|---|
| stock | `anti-evil-maid-4.2.1-1.fc41.noarch.rpm` from `yum.qubes-os.org/r4.3/current/host/fc41`, signature checked (`rpm-K.log`), sha256 `16957a2b…` |
| branch | built with `rpmbuild` in Fedora 41 from commit `f5cca706` (`rpms/anti-evil-maid.spec.pr`), sha256 `0d56bc8e…` |
| reverted | the branch with its three commits reverted (`cc6cdafc`). Its tree is the tree of `main` (`1c50dda5`), and its built payload is identical to the stock package, file by file (`rpms/payload-compare.log`). So the stock runs are also the reverted runs. |

The helper packages (tpm-extra, trousers-changer, scrypt) came from the same Qubes repository, in the same versions for both runs.

## Results

| Step | stock 4.2.1 | branch |
|---|---|---|
| `anti-evil-maid-install -F` on a stick labelled `../qubes` | `renamed '/var/lib/anti-evil-maid/../qubes' -> '/var/lib/anti-evil-maid/aem'`, `/var/lib/qubes` gone | no rename, `/var/lib/qubes/qubes.xml` kept |
| `anti-evil-maid-install -F -s 'a/b'` | usage, rc=1 | usage, rc=1 (same rule, now in the library) |
| `-s .b`, then relabel to `-s .c` | `renamed '…/aem.b' -> '…/aem.c'` | same |
| normal boot with the stick (boot2) | secret shown, `Freshness token valid`, resealed and synced | same |
| manual `anti-evil-maid-seal ''`, the stick's `aem` a symlink to `/root/victim` | `KEEP-ME` deleted, sealed blobs written to `/root/victim/tpms` | `Refusing to sync: /mnt/anti-evil-maid/aem/aem is a symlink`, `KEEP-ME` kept |
| boot with `aem/tpms` on the stick a symlink to `/etc` (boot3) | freshness unsealing fails, the seal service replaces the symlink with a directory on the stick | same |
| boot with the stick labelled `aem/../../../lib` (boot4) | unseal accepts it. The seal service then writes `/var/lib/secret.fre` and mounts the stick read-write at `/mnt/anti-evil-maid/aem/../../../lib`, which resolves to `/usr/lib` | `has wrong label: aem/../../../lib`, seal service skipped, nothing written |
| manual seal with the suffix that an older initramfs caches for that label | writes `/var/lib/secret.fre` | `Invalid AEM media label: aem/../../../lib`, rc=1 |

In the manual symlink seal, rc=124 on the branch comes from the test's `timeout 90`. The seal script's error handler
waits for Enter after "Failed to seal secrets".

The relabel step ends with rc=1 on both packages. The installer asks "Proceed? [y/N]" because the moved directory
already has a freshness slot, and the test gives it no input.

CI's two shellcheck commands pass on each of the three commits with shellcheck 0.11.0. The output is in `shellcheck-ci.log`.

## Not tested

Not tested: a real DRTM launch (Intel TXT with tboot) and the PCR 17-19 values it produces, booting
Xen, a hardware TPM, and booting from the AEM stick itself. In the VM the kernel boots directly, and sealing uses PCRs
0 and 13 instead of 13, 17, 18 and 19. The changed code doesn't touch the TPM or TXT paths.

## Environment

- Host: a KVM host running QEMU 10.2 and swtpm 0.10.2 in a Fedora 44 container. The VM had a TPM 2.0 on tpm-tis and two
  USB sticks. KSM was on. Nothing here depends on timing or memory.
- Guest: the Fedora 41 cloud image (checksum verified) with kernel 6.11.4. The kernel command line names the LUKS volume
  as on dom0.
- The test installs xen-hypervisor so that the AEM GRUB script finds a Xen image. It also installs xxd, which the AEM
  library and its dracut module need.
- `scripts/bootdrive.py` watches the serial console. It presses Enter at the AEM prompt and unplugs stick 1 when sealing
  asks for it, as a user would.

## Files

- `stock/` and `pr/` hold the install log, one journal excerpt per boot, the manual steps and the full serial console.
- `rpms/` holds the spec, the commit ids and the payload comparison.
- `scripts/` holds everything the test ran. `run.sh` drives the steps above.
- The top folder holds the shellcheck output, the signature check and the LUKS setup log.

Written with AI assistance: an AI model rewrote the patch, ran both test runs and wrote this page.

<!-- models: QubesOS/qubes-antievilmaid#49 -->
## Models used for each step of QubesOS/qubes-antievilmaid#49

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB: found in the 9-12 Dec expansion passes; no record names the session or model) |
| verification | unknown for the 12 Dec run (RESUBMIT-ATTRIB), Claude Opus 5.5 (lane RESUBMIT-V3-antievilmaid, 16 Dec: rebuilt test VM, stock and branch runs, payload comparison) |
| code | Claude Opus 5.5 (lane RESUBMIT-V3-antievilmaid, 16 Dec: every changed line rewritten; the earlier head bb057f9 by Gemini 4 Neon is fully replaced, no line reused) |
| review | Claude Fable 5.2 (C1-review-fable, earlier head), Gemini 4 Carbon (C2-review-carbon, earlier head), GPT 6.3 Astra (council rounds 1-3 on this revision: plan, patch, shape), GPT 6.3 Astra (prose rounds 1-2 on this body and title) |
| text | Claude Opus 5.5 (prose_writer.py session, then cut-only prose rounds by GPT 6.3 Astra; proof README and commit messages by Claude Opus 5.5 in this lane) |
| kind judgement | Claude Opus 5.5 (SEC-KIND-XFAM, 14 Dec: stays [bug:mid]) |
<!-- /models: QubesOS/qubes-antievilmaid#49 -->
