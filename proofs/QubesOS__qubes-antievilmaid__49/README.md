# qubes-antievilmaid#49, earlier head `bb057f93`: crafted AEM sticks in a TPM 2.0 VM, stock and patched

The stock anti-evil-maid package used the label and the files of an AEM stick in paths without checking them. Installing on a stick labelled `../qubes` moved `/var/lib/qubes` away. A boot with a stick labelled `aem/../../../lib` mounted the stick over `/usr/lib`. A manual seal followed a symlinked `aem` directory and deleted files at its target. With head `bb057f93` of the pull request, the installer kept the directory and relabelled the stick, and the boot and seal scripts refused the other cases.

Both package builds ran in a throwaway Fedora 41 VM configured like a Qubes dom0 for AEM: LUKS2 root, TPM 2.0 (swtpm) and two USB sticks. The test ran `anti-evil-maid-tpm-setup` and `anti-evil-maid-install`. At boot, the initramfs ran the dracut module `anti-evil-maid-unseal`. `anti-evil-maid-seal` ran as the boot service and once by hand. The crafted cases start from an AEM stick whose label or files were changed by hand. The traces are [`trace-stock.txt`](trace-stock.txt) and [`trace-pr.txt`](trace-pr.txt).

Pull request: [QubesOS/qubes-antievilmaid#49](https://github.com/QubesOS/qubes-antievilmaid/pull/49), for the issue [QubesOS/qubes-issues#11382](https://github.com/QubesOS/qubes-issues/issues/11382), both open on 18 December 2026. The pull request was reworked since, and it links the [rework record](../QubesOS__qubes-antievilmaid__49-rework/README.md) as its test. It treats the problem as a bug rather than a security issue, because AEM doesn't protect against someone changing its media.

## Result

| Step | stock 4.2.1 | PR build |
|---|---|---|
| 1. Install on a stick labelled `../qubes` | Qubes data moved away | Qubes data kept |
| 2. Second stick: freshness slot | slot 0 again | slot 1 |
| 3. Normal boot with the AEM stick | works | works |
| 4. Manual seal, `aem` a symlink | follows it | refuses |
| 5. Boot, `aem/tpms` a symlink | goes on | stops |
| 6. Boot, stick label with `../` | mounts the stick on `/usr/lib` | stops early |
| 7. `find` in the initramfs | not checked | present |

1. The install ran `anti-evil-maid-install -F`. Stock printed `renamed '/var/lib/anti-evil-maid/../qubes' -> '/var/lib/anti-evil-maid/aem'`, and the Qubes data directory `/var/lib/qubes` was gone. The PR build kept `/var/lib/qubes` and relabelled the stick `aem`.
2. The second stick was installed with `-s .b`. Stock assigned slot 0 to both sticks. The PR build assigned the second stick slot 1.
3. With both builds, the secret was unsealed and shown, and sealing and sync worked.
4. The seal was `anti-evil-maid-seal ''`, run by hand with the `aem` of the stick a symlink to `/root/victim`. Stock followed it: `/root/victim/tpms/KEEP-ME` was deleted, and the sealed blobs were written there. The PR build printed `Refusing to sync: symlink on AEM device`, and `/root/victim` was untouched.
5. `aem/tpms` on the stick was a symlink to `/etc`. Stock unseal copied it and went on. The PR build printed `AEM boot device … contains symlinks`, and unseal stopped.
6. The label was `aem/../../../lib`. The PR build printed `AEM boot device … has wrong label: aem/../../../lib`. There was no `/run/anti-evil-maid`, the seal service was skipped, and nothing was mounted.
7. `lsinitrd` showed `usr/bin/find` in the initramfs of the PR build.

With the stick labelled `aem/../../../lib`, the stock unseal accepted the label. The seal service then wrote `/var/lib/secret.fre`. It mounted the stick on `/mnt/anti-evil-maid/aem/../../../lib`, which is `/usr/lib`. The journal shows `usr-lib.mount: Deactivated successfully`.

For the normal boot of the PR build, [`pr/boot2-screen.png`](pr/boot2-screen.png) shows the unsealed secret, and [`pr/boot2.log`](pr/boot2.log) shows the seal service finishing:

```text
[   55.742253] aem-e2e systemd[1]: Finished anti-evil-maid-seal.service - Anti Evil Maid sealing.
```

## Packages

- Stock: `anti-evil-maid-4.2.1-1.fc41.noarch.rpm` from `yum.qubes-os.org/r4.3/current/host/fc41`, signature checked with the Qubes 4.3 key (sha256 `16957a2b…`). Its files are identical to a build of upstream `main` `c085d776`.
- PR build: built with `rpmbuild` from PR head `bb057f93` (spec from `anti-evil-maid.spec.in`, release `1.pr49`, sha256 `babc1fca…`).
- Both were installed with `tpm-extra-4.2.1`, `trousers-changer-4.2.2` and `scrypt-1.3.3` from the same Qubes repository.

## Environment

- A KVM host with KSM on. Nothing here is timing or memory sensitive. QEMU 10.2.2 ran in a Fedora 44 container, with SeaBIOS and a `swtpm` 0.10.2 TPM 2.0 on `tpm-tis`. The USB controller was `qemu-xhci`, with two `usb-storage` sticks of 512 MB and 600 MB.
- Guest: `Fedora-Cloud-Base-Generic-41-1.4` with kernel `6.11.4-301.fc41`. Its root was moved to LUKS2 on a second disk ([`luksroot.log`](luksroot.log)), with `rd.luks.uuid=` on the kernel command line as on a Qubes dom0.
- The VM booted the kernel directly, without Xen or a DRTM launch via tboot. The AEM config `/etc/anti-evil-maid.conf` seals to `--pcr 0 --pcr 13` here. The usual setting is `--pcr 13 --pcr 17 --pcr 18 --pcr 19`, but only a TXT launch extends PCRs 17-19.
- `xen-hypervisor` is installed only so that `grub2-mkconfig` works, as on dom0. The AEM file `/etc/grub.d/19_linux_xen_tboot` needs a Xen image. [`attempts/out-stock-1-no-xen`](attempts/out-stock-1-no-xen/) shows the failure without it.
- [`scripts/bootdrive.py`](scripts/bootdrive.py) watches the serial console during boot. It answers the AEM "Press ENTER" prompt after a QEMU `screendump` of the whole screen. When sealing asks for it, it unplugs stick 1 (`device_del`), as a user would, and `driver.sh … replug` plugs it back.

## Not covered

- A real DRTM launch (Intel TXT / tboot) and the PCR 17-19 values it produces.
- Booting Xen, a hardware TPM, and booting from the AEM stick itself.

The PR doesn't change those parts.

## Files

- [`stock/`](stock/) and [`pr/`](pr/): the logs of each build.
  - `install.log`: the install.
  - `boot*.log`: the journal of the AEM units per boot, with mounts and files.
  - `console.log`: the full serial console, ANSI codes stripped.
  - `*-bootdrive.out`: the output of the boot driver.
  - `*-screen.png`: the whole VGA screen at the AEM prompt.
  - `symlink-seal.log` and `prep-*.log`: the symlink seal and the preparation of the crafted sticks.
- Notes on the stock run: `boot4-normal-again.log` is a normal boot, because the relabel before it failed while the stick was still unplugged. The label test is `boot5-label.log` plus `boot5-label-usr-lib-mount.log`. `undo-tpms-symlink.log` failed for the same reason, so stick 1 kept a `tpms.real` copy, which doesn't change the later steps.
- [`scripts/`](scripts/): everything that was run.
- [`rpms/`](rpms/): the spec used and the commit ids.
- [`luksroot.log`](luksroot.log): the preparation of the VM.
- [`harness-install-rename.log`](harness-install-rename.log): the earlier harness run of the same install lines against a fake root.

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

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
