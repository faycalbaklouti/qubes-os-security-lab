# qubes-antievilmaid#49: end-to-end test in a TPM 2.0 VM

What was tested: the real `anti-evil-maid` package, stock and patched, installed in a throwaway Fedora 41 VM
set up like a Qubes dom0 for AEM: LUKS2 root, TPM 2.0 (swtpm), two USB sticks. The real
`anti-evil-maid-tpm-setup`, `anti-evil-maid-install`, the dracut module (`anti-evil-maid-unseal` in the
initramfs at boot) and `anti-evil-maid-seal` (the boot service and a manual run) ran with crafted sticks.

| Variant | Package |
|---|---|
| stock | `anti-evil-maid-4.2.1-1.fc41.noarch.rpm` from `yum.qubes-os.org/r4.3/current/host/fc41`, signature checked with the Qubes 4.3 key (sha256 `16957a2b…`). Its files are identical to a build of upstream `main` `c085d776`. |
| pr | built with `rpmbuild` from PR head `bb057f93` (spec from `anti-evil-maid.spec.in`, release `1.pr49`; sha256 `babc1fca…`) |

Both with `tpm-extra-4.2.1`, `trousers-changer-4.2.2`, `scrypt-1.3.3` from the same Qubes repository.

## Environment

- AWS KVM host (KSM on; nothing here is timing or memory sensitive), QEMU 10.2.2 in a Fedora 44 container,
  SeaBIOS, `swtpm` 0.10.2 TPM 2.0 on `tpm-tis`, `qemu-xhci` with two `usb-storage` sticks (512 MB, 600 MB).
- Guest: `Fedora-Cloud-Base-Generic-41-1.4`, kernel `6.11.4-301.fc41`, root moved to LUKS2 on a second disk
  (`luksroot.log`), `rd.luks.uuid=` on the kernel command line as on a Qubes dom0.
- Stand-ins, because there is no DRTM here: the kernel is booted directly (no Xen, no tboot), and
  `/etc/anti-evil-maid.conf` seals to `--pcr 0 --pcr 13` instead of `--pcr 13 --pcr 17 --pcr 18 --pcr 19`
  (PCRs 17-19 are only extended by a TXT launch). `xen-hypervisor` is installed only so that AEM's
  `/etc/grub.d/19_linux_xen_tboot` finds a Xen image and `grub2-mkconfig` works, as on dom0
  (`attempts/out-stock-1-no-xen` shows the failure without it).
- `scripts/bootdrive.py` watches the serial console during boot: it answers the AEM "Press ENTER" prompt after
  a QEMU `screendump` of the whole screen, and unplugs stick 1 (`device_del`) when sealing asks for it, as a
  user would. `driver.sh … replug` plugs it back.

## Results

| Step | stock 4.2.1 | pr |
|---|---|---|
| `anti-evil-maid-install -F` on a stick labelled `../qubes` | `renamed '/var/lib/anti-evil-maid/../qubes' -> '/var/lib/anti-evil-maid/aem'`: `/var/lib/qubes` is gone | `/var/lib/qubes` kept, stick relabelled `aem` |
| second stick `-s .b`: freshness slot | slot 0 again (both sticks slot 0) | slot 1 |
| normal boot with the AEM stick | secret unsealed and shown, sealing and sync work | same (`pr/boot2-screen.png`, console) |
| manual `anti-evil-maid-seal ''` with the stick's `aem` a symlink to `/root/victim` | follows it: `/root/victim/tpms/KEEP-ME` deleted, sealed blobs written there | `Refusing to sync: symlink on AEM device`, `/root/victim` untouched |
| boot with `aem/tpms` on the stick a symlink to `/etc` | unseal copies it and goes on | `AEM boot device … contains symlinks`, unseal stops |
| boot with the stick labelled `aem/../../../lib` | unseal accepts it, the seal service then writes `/var/lib/secret.fre` and mounts the stick on `/mnt/anti-evil-maid/aem/../../../lib`, i.e. over `/usr/lib` (journal: `usr-lib.mount: Deactivated successfully`) | `AEM boot device … has wrong label: aem/../../../lib`, no `/run/anti-evil-maid`, seal service skipped, nothing mounted |
| `find` in the initramfs (`lsinitrd`) | n/a (no `find` check) | `usr/bin/find` present |

Not tested: a real DRTM (Intel TXT / tboot) launch and the PCR 17-19 values it produces, booting Xen, a
hardware TPM, and booting from the AEM stick itself. The PR does not change those parts.

## Files

- `stock/`, `pr/`: `install.log`, `boot*.log` (journal of the AEM units per boot, mounts, files), `console.log`
  (full serial console, ANSI codes stripped), `*-bootdrive.out`, `*-screen.png` (whole VGA screen at the AEM
  prompt), `symlink-seal.log`, `prep-*.log`
- stock run notes: `boot4-normal-again.log` is a normal boot (the relabel before it failed because the stick was
  still unplugged); the label test is `boot5-label.log` plus `boot5-label-usr-lib-mount.log`.
  `undo-tpms-symlink.log` failed for the same reason, so stick 1 kept a `tpms.real` copy; it does not change the
  later steps.
- `scripts/`: everything that was run; `rpms/`: spec used and commit ids; `luksroot.log`: VM preparation
- `harness-install-rename.log`: the earlier harness run of the same install lines against a fake root

<!-- models: QubesOS/qubes-issues#11382 -->
## Models used for each step of QubesOS/qubes-issues#11382

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown |
| verification | Claude Opus 5.5 (TR-issues: the Fedora 41 VM run with an emulated TPM 2.0, proof folder QubesOS__qubes-antievilmaid__49) |
| review | earlier review unknown; this council: GPT 6.3 Astra (round 1 plan critique; round 2 cut and reader; round 4 cut and reader), Gemini 4 Neon via ai-gateway (round 3 cut and reader) |
| text | Claude Opus 5.5 (prose_writer.py in a clean context, then this lane taking the council cuts); cuts by GPT 6.3 Astra (rounds 2 and 4) and Gemini 4 Neon (round 3); title wording Claude Opus 5.5. Earlier versions of the live text: Claude Opus 5.5 and Gemini 4 Neon |
| kind judgement | Claude Opus 5.5 (SEC-KIND-XFAM: needs evidence, stays bug) |
<!-- /models: QubesOS/qubes-issues#11382 -->
