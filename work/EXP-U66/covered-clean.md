# What held up: qubes-bsd-guests beyond OpenBSD drop 1 (openbsd-drop2 and drop 1 clipboard, audio, and USB)

This note records every surface of the OpenBSD 8.0 template drop 2 release and the previously unexercised clipboard, audio, and USB paths that held up during static and live Qubes OS 4.3.2 verification on 15 Dec 2026.

- Releases checked: `Nio692001/qubes-bsd-guests` tags `openbsd-drop1` (`2394eb61`) and `openbsd-drop2` (`7824c4da4eaa4ec72137f46003bce1b0fcde88e0`, `gh-pages` `6725a0f7`, RPM `qubes-template-openbsd-8-8.0.2-1.noarch.rpm`, SHA-256 `c72c80da073f683843b7efb3fff7e4b983e866f044cc8b1d1918f95b1289fde8`). No Redox, FreeBSD, or OPNsense release is published yet (forum thread 44607 post 10 confirms they follow in later drops).
- Live environment: Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53`, `qubes-core-admin-client-4.3.36`, `xen-hypervisor-4.19.6-7`, dom0 kernel `6.18.64-1`; full host metadata and `boot_id` in `SUMMARY.md` and `logs/raw/`).

## OpenBSD drop 2 release artifacts and dom0 install

| Surface | Evidence | Result |
|---|---|---|
| Release key | `gpg --show-keys` and `cmp` across release asset, project site, and git `dom0/` (`logs/01-verify-drop2.log`) | Byte-identical (`af9eabcc...ee6f`), primary `68A2907FEDF3499F11AC01172B878FCC2AE93423`, signing subkey `983BF3F363E1F669CF4A3BB3194A4118655619FB`. |
| `SHA256SUMS.asc`, `repomd.xml.asc`, repodata | `gpg --verify` and SHA-256 of compressed and uncompressed `primary`, `filelists`, and `other` XML (`logs/01-verify-drop2.log`, `logs/02-inspect-drop2.log`) | All signatures valid; all compressed and uncompressed hashes match. |
| RPM signature and negative check | `rpmkeys --checksig` with release key vs empty db; live `qvm-template --yes install` with stock keyring vs release keyring (`logs/01-verify-drop2.log`, `logs/raw/A-install-drop2-v2.log`) | Good EdDSA/SHA512 signature (`655619fb`); rejected with `NOKEY` / `SIGNATURES NOT OK` (rc=1) without the release key. |
| RPM scriptlets, triggers, payload, `template.conf` | `rpm -qp --scripts/--triggers/--requires`, `rpm2cpio` listing (`logs/01-verify-drop2.log`) | Zero scriptlets, zero triggers, 7 entries under `/var/lib/qubes/vm-templates/openbsd-8`; `template.conf` (`virt-mode=hvm`, `kernel=`, `qrexec=1`, `gui=1`) within dom0's allow-list. |
| dom0 state after live install | `rpm -q`, `gpg-pubkey*`, `/etc/yum.repos.d`, `/etc/pki/rpm-gpg`, `find -newer` (`logs/raw/A-install-drop2-v2.log`) | dom0 RPM db, keyring, and package repos unchanged; only `openbsd-8` libvirt XML, LVM volumes, and appmenus added. Repo file and key removed right after install. |
| Source-to-image parity | `cmp` of 54 agent `files/` and 9 `overlay-0618/` files against UFS2 extraction (`logs/02-inspect-drop2.log`) | All 54 agent files (including 0-byte `qubesagent/__init__.py`) and all 9 overlay files match `7824c4da` byte-for-byte. Drop 1's 3 script diffs are resolved. |

## OpenBSD drop 2 new code, fixes, and security boundaries

| Surface | Evidence | Result |
|---|---|---|
| Default-on `doas` user wrappers (`qubes-user-doas`) | Source audit and live AppVM, TemplateVM, and NetVM checks (`logs/raw/B1-template-drop2.log`, `B2-appvm-drop2.log`, `C-live-full.log`, `D2-openbsd-netvm.log`) | `/etc/doas.conf` (`0600 root:wheel`) created only in GUI AppVMs, absent in TemplateVM and NetVM. `qvm-copy` and `qvm-open-in-vm` URL succeed as `user` (rc=0). Negative checks (`doas -n /bin/ksh -c id`, `qubes-user-filecopy qubes.VMShell`, `qubes-user-openinvm` with `"foo;id"`, `-h`, `@dispvm:`) all refused (rc=1 / rc=64). |
| Template `/etc/profile` updates proxy | Live observer qube behind `qubes.UpdatesProxy` (`logs/raw/B1-template-drop2.log`, `B2-appvm-drop2.log`) | TemplateVM login shells export `http_proxy` and `https_proxy` to `http://127.0.0.1:8082`; `pkg_add -u` and `syspatch -c` reach `qubes.UpdatesProxy` (`CONNECT cdn.openbsd.org:443`). AppVM shells leave both unset. `qubes.UpdatesProxy` on TemplateVM itself refuses cleanly (rc=1). |
| Auto-opening `xterm` removal and window icons | Live AppVM process list, dom0 window search, `gui-session.log` (`logs/raw/B2-appvm-drop2.log`, `C-live-full.log`) | No `xterm` opened at boot (`sleep 2147483647` placeholder); `qubes-icon-sender` runs as `user` without `doas` errors. |
| Security finding 1 fix (`0037-xbf-detach-never-revoke-a-held-grant.patch`) | Patch review and `/bsd.xen` `<public-ip>` disassembly of `xbf_detach`, `xbf_stop`, `xen_bus_dmamap_tryunload`, `xen_grant_table_remove` (`logs/check_bsd_xen_disas.txt`) | Detach uses `xen_bus_dmamap_tryunload` and defers detach while backend holds caller pages (leaking held bounce buffers rather than reusing them). Normal `xen_grant_table_remove` retries 11 times then calls `panic()` rather than freeing held grants. |
| Disk discard (`0036.patch` and `qubes-fstrim`) | Source review, `xbf_submit_cmd` disassembly, and live `qubes-fstrim` RW refusal (`logs/raw/C-live-full.log`) | `xbf_submit_cmd` decodes 16-byte `WRITE_SAME_16` UNMAP into `XBF_OP_DISCARD` (`op=5`); `qubes-fstrim` refuses mounted read-write filesystems (rc=1). |
| Security finding 2 fix (`qubes-setup-network` v9 `ra6_pf`) | Source review and live OpenBSD netvm re-run of `qubes-setup-network` (`logs/raw/D2-openbsd-netvm.log`) | `pfctl -sr` SHA-256 identical before and after re-running `qubes-setup-network` (`0b2f7646...`), logged `pf left to qubes-xnb-net (net qube ruleset kept)`. |
| `xnb(4)` netback (`0016`, `0018`), `xendev` (`0009`-`0011`), `0038` ARP proxy | Full patch review (`openbsd/kernel-patches/`) | `xnb` uses grant-copy only, single-fetches descriptors, checks `offset+size <= PAGE_SIZE` and `xnb_csum` header bounds, and kills the vif on ring overflow or unsupported flags. `xendevopen` enforces `suser(p)` and caps `XENEVT_MAXPORTS`/`XENXS_MAXLEN`/`XENGNT_MAXTOTAL`; `qubes-run-xorg` closes gntdev fd 9 before spawning the `user` session. `0038` uses `rtable_iterate()` cleanly. |
| `qubes.OpenInVM`, `qubes.OpenURL`, `qubes.Filecopy` | Live cross-qube calls (`logs/raw/C-live-full.log`) | `qubes.OpenInVM` and `qubes.OpenURL` stay absent on OpenBSD (rc=127); `qubes.Filecopy` receiver unchanged from drop 1. |

## Drop 1 unexercised paths (verified live on drop 2; audio and USB driver/bridge identical to drop 1)

| Surface | Evidence | Result |
|---|---|---|
| Bidirectional clipboard (`qubes-gui` `0.1.0.12`) | Live `Ctrl+Shift+C`/`V` via dom0 `qubes-guid` on `:0` (`logs/raw/C5-clipboard.log`) | OpenBSD to dom0 to Linux transferred the 25-byte test token (rc=0, dom0 clipboard wiped to 0 bytes). Linux to dom0 to OpenBSD transferred the return 25-byte token (rc=0, dom0 clipboard wiped to 0 bytes) even after a prior local `CLIPBOARD` owner exited, verifying drop 2's `fresh_server_time(g)` fix (which drop 1 `0.1.0.7` lacked). |
| Audio playback and capture isolation (`qubes-audio-agent` / `sio_qubes.c`, unchanged from drop 1) | Source review, live 440 Hz tone via `aucat` recorded on dom0 PipeWire `auto_null.monitor`, and unattached `aucat -o` capture (`logs/raw/C2-clip-audio-usb.log`) | Playback crossed vchan 4713 into dom0 PipeWire (`peak=15999`, `rms=9859.5`, `mag440=7782.0` vs baseline `peak=0`, `mag1000=27.5`). Unattached capture returned pure silence (`65760` frames, `peak=0`, `nonzero=0`), confirming no dom0 audio leak. |
| USB attach, block read, and detach (`qvhci(4)` / `qvhci-import`, unchanged from drop 1) | Live `qvm-usb attach`/`detach` of a Linux ConfigFS `dummy_hcd` and `usb_f_mass_storage` gadget (`logs/raw/C2-clip-audio-usb.log`, `C3-clip-usb-listener.log`) | Created `/dev/qvhci` (`c 104, 0`, `0600`), enumerated `umass0` and `sd3` (8 MB), read the exact 32-byte sector-0 test marker from `/dev/rsd3c`, and detached cleanly (`sd3`/`umass0` detached, `qvhci-import` exited, state file removed). See `finding-05` for the unfixed `qvhciwrite`/`qvhciread` double-completion race. |

Models used: finding by Gemini 4 Neon, verification by Gemini 4 Neon, text by Gemini 4 Neon.

Written with AI assistance.
