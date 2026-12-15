# EXP-U34: a nested lab running the R4.4 development packages, and the regression set on it

**Result:** a Qubes OS R4.4 development system ("Qubes release 4.4.1 (Rdevel)") was installed from the signed weekly
development ISO, updated from `rdevel/current-testing` (no package built by us), verified through bring-up, and
saved as a read-only base image that other lanes can overlay (`/srv/e2e/base/base-r44dev-20261214.qcow2`, 28.9 GB,
sha256 `bba5bd4beff5cdb84ec065417e5159522a4083bb9e9114b6d6421305249eff1b`; usage: `LAB.md`). On that running system,
the four Xen fixes from EXP-U16 finding 01 (XSA-524, 525, 535, 543) are confirmed missing in the installed and
running hypervisor. Across the 19 in-scope open PRs in the regression set, **18 still reproduce on `main`**, **1 does
not apply** on this lab (`qubes-core-agent-linux#712`, Arch Linux only), and **0 are already fixed on `main`**. No
new security regression unique to `main` was found in this set.

Evidence tier for all live runs: nested Qubes lab (QEMU/KVM on `aws4`, emulated VT-d), KSM on at L0. Host CPU steal
reached ~60% on `aws4` during part of the regression pass; see Section 5.

## 1. How R4.4 can be installed today (`install-sources/README.md`)

There is no R4.4 release, release candidate, or `r4.4` repository as of 14 Dec 2026. The development version is
published as `devel` (`rdevel` in repository URLs): dom0 and VM packages sit in `rdevel/current-testing` (`current`
and `security-testing` are empty), templates in `templates-itl-testing`, and weekly signed development ISOs on
`qubes.notset.fr/iso-testing/` (tested by openQA; `Qubes-devel.202612061907` passed all install jobs). The devel
package keys (`02B0F900...`, `E885D929...`, `BA9DEE01...`, `DFD63CA4...`) are in `QubesOS/qubes-secpack` (`808dbca`,
added by commits `761ada7`/`eded22e` signed by the master-key-certified secpack key `D655A4F21830E06A`). The ISO
itself is signed by the "Qubes OS Weekly Builds Signing Key" (`9B7E61D3BB70C4B1335CE5B67B72A119CCCA57BB`), which is
not in `qubes-secpack` (`install-sources/secpack-key-chain.log`). All 1,378 RPMs on the ISO verified cleanly
(`install-sources/aws4/logs/iso-rpm-sigs.log`).

## 2. The lab (`LAB.md`, `bringup/`, `image/`)

Path used: the brief's first choice — unattended install from the signed weekly ISO `Qubes-devel.202612061907-x86_64.iso`
(sha256 `e74fdfb9...`), graphical initial setup, then dom0 (49 packages) and template (`fedora-44-xfce`,
`debian-13-xfce`) updates from `rdevel/current-testing`. No package was built by us.

Bring-up on the settled system (`bringup/README.md`, `bringup/dom0/EXP-U34/bringup.log`, dom0 `boot_id
1b18f194-5aac-4767-bac7-7fdd2aba80ce`):

- Xen `4.22.0` (`xen-hypervisor-4.22.0-1.18.fc41`), dom0 kernel `6.18.66-2.qubes.33.fc41`, default VM kernel `6.18.66-2.33.fc41`.
- `qubes-core-dom0-4.4.1-1.96`, `qubes-core-dom0-linux-4.4.1-1.30`, `qubes-core-qrexec-dom0-4.4.2-1.23`, `qubes-gui-daemon-4.4.0-1.14`, `qubes-audio-daemon-4.4.0-1.14`, `python3-qubesadmin-4.4.3-1.64`, `qubes-usb-proxy-dom0-4.3.8-1.13`.
- `qubesd`, `qubes-qmemman`, `qubes-db-dom0`, `qubes-meminfo-writer-dom0`, `lightdm` active; `qubes-dom0-update --check-only` reports no newer packages.
- Four templates installed (`fedora-44-xfce` agent `4.4.2-1.42`, `debian-13-xfce` agent `devel43`, `whonix-gateway-18`, `whonix-workstation-18`).
- `sys-net` (HVM, e1000e `00:03.0`), `sys-firewall` (disposable), and `sys-usb` (disposable HVM, xHCI `00:04.0` `no-strict-reset=True`) running; `qvm-run` answered `qrexec-ok` in all three.
- AppVM `untrusted` -> `sys-firewall` -> `sys-net`: HTTPS `200` 3/3.
- Disposable `qvm-run --dispvm=default-dvm` ran in preloaded `disp1466` in 24 s (exit 0).
- GUI visible on the lab's real display (`bringup/screenshots/gui-qube-window.png`: Xfce desktop with Qubes tray widgets and a yellow-framed `[personal]` terminal).

Base image saved read-only (`0444`) next to the untouched R4.3.2 base (`base-20261212.qcow2`):
`/srv/e2e/base/base-r44dev-20261214.qcow2`, sha256 `bba5bd4beff5cdb84ec065417e5159522a4083bb9e9114b6d6421305249eff1b`
(`image/save-base.log`).

## 3. EXP-U16 finding 01 on the running hypervisor (`xsa/README.md`)

**Confirmed missing.** The running Xen hypervisor's build ID (`0996e8ad9f9b3b3cc52d4f59fe29404eec3576d5`) matches
`/boot/xen-4.22.0.gz` from `xen-hypervisor-4.22.0-1.18.fc41` (`rpm -V` clean, signed by devel host key
`c7abbe591cbe626c`). Its package changelog names XSA-523 and XSA-515 and has `0` entries for XSA-524, 525, 535, or
543 (`xsa/xsa-running-hypervisor.log`). Its SRPM (`xen-4.22.0-1.18.fc41.src.rpm`, sha256 `ab521a37...`) ships only
`0500-xsa515.patch` as an XSA patch file, and all four advisory fixes (`xsa524`, `xsa525-1..3`, `xsa535-1..3`,
`xsa543`) still apply cleanly on top of the SRPM's 64 spec patches (`xsa/xsa-srpm-check.log`). Because `rdevel` is
an unreleased, test-only repository without security support, this confirms EXP-U16 finding 01 as a packaging state
rather than a new submission.

## 4. Regression set (`regression/README.md`, `regression/regression-states.md`)

All runs used dom0 `boot_id d8fb6da3-e4e7-4b07-b7b4-7b2107b82a6d` on an overlay of `base-r44dev-20261214.qcow2`
with stock R4.4 packages pinned to `origin/main` (`regression/logs/pin-{dom0,vm}-vs-main.log`,
`regression/logs/pin-gui-binaries.log`).

| PR (tag) | Verdict on `main` | Key R4.4 observable | Log |
|---|---|---|---|
| `qubes-core-admin#999` (`sec:mid`) | still reproduces on main | Expired `accept icmp expire=+75s` stays in NetVM QubesDB after qubesd restart (cases A & B); `3/3` pings leave fw | `regression/logs/999-r44-stock.log` |
| `qubes-core-admin#1000` (`sec:high`) | still reproduces on main | Named & unnamed disposables of `0 drop` template have no `firewall.xml`; after qubesd restart `e2e-u34-n10` reverts to `0 accept`, `3/3` pings leave fw | `regression/logs/1000-r44-stock.log` |
| `qubes-core-admin#1022` (`bug:mid`) | still reproduces on main | 24 x 3000 B `FeaturesRequest` crashes `admin.Events` listener, `qvm-start-daemon --watch`, and Qubes Domains Widget (`LimitOverrunError`) | `regression/1022/live-r44.log` |
| `qubes-core-agent-linux#704` (`sec:mid`) | still reproduces on main | Tightened `drop tcp 2000-20000` / `drop icmp` blocks new TCP (`Errno 113`) while existing `[OFFLOAD]` TCP (4,500 B / 45 receives) and ICMP (`45` replies) continue | `regression/logs/704-r44-stock-verify.log` |
| `qubes-core-agent-linux#705` (`bug:mid`) | still reproduces on main | `table ip qubes` `forward` has `policy accept`; unsolicited uplink packets forwarded `4/4` to VPN, second NIC, and docker bridge | `regression/logs/705-r44-stock.log` |
| `qubes-core-agent-linux#710` (`bug:mid`) | still reproduces on main | IPv6-disabled NetVM loads `qubes-ipv6.nft` (`forward policy accept`) and accepts RA global addr + default route | `regression/logs/710-r44-stock.log` |
| `qubes-core-agent-linux#711` (`bug:mid`) | still reproduces on main | DNS switch OLD -> NEW -> drop leaves `[OFFLOAD]` UDP/53 (25 + 13 queries) and TCP/53 (24 msgs) pinned to OLD | `regression/logs/711-r44-stock.log` |
| `qubes-core-agent-linux#712` (`sec:high`) | does not apply | Arch Linux pacman master-key remediation; no Arch template in R4.4 devel and no proof script (source still lacks remediation on `main`) | `regression/regression-states.md` |
| `qubes-core-agent-linux#715` (`bug:mid`) | still reproduces on main | `qvm-open-in-vm` (`--view-only` and edit) executes `.desktop` `Exec=` in `fedora-44-xfce` (`panel-desktop-handler.desktop`) | `regression/715/f01-r44-stock.log` |
| `qubes-core-qrexec#262` (`bug:mid`) | still reproduces on main | Real file `0600 user:user`; sandbox allows `dom0` target rule and `+test.U34Reg+X` writes a rule causing `PolicySyntaxError` | `regression/log262/run.log` |
| `qubes-gui-daemon#190` (`bug:mid`) | still reproduces on main | Pasting 2560x1600 (16.4 MB) RGBA image killed target `e2e-u34-cb`'s `qubes-guid` (`alive: NO`, `libvchan_is_eof`) | `regression/190/t190-r44.log` |
| `qubes-gui-daemon#193` (`sec:high`) | still reproduces on main | `framed_ovr_bad_states=5/5`; `C-600x450@0,0` sets `ovr=1` while framed and covers `70.8%` of the xfwm4 title band | `regression/193/t193-r44.log` |
| `qubes-gui-daemon#198` (`sec:high`) | still reproduces on main | `/audio-input` stays `1` for `7421 ms` (slow reader, `871,428` B post-detach audio leaked) and `7611 ms` (stalled) | `regression/198/t198-r44.log` |
| `qubes-gui-daemon#200` (`bug:mid`) | still reproduces on main | Post-drain `CORK`/`UNCORK` aborts `pacat-simple-vchan` (`SIGABRT` in `pa_stream_is_corked`); 500k `UNCORK` flood logs 500k lines, RSS 6.1 -> 67.4 MB | `regression/198/coredump-200pd.log`, `regression/198/t200-flood-r44.log` |
| `qubes-core-admin-client#545` (`bug:mid`) | still reproduces on main | `missing-private.bk` and `tar-error.bk` verify `exit=0` (`Done.`); `big-xml.bk` raises `XMLSyntaxError`; `scrypt-work.bk` hits 60 s timeout (`124`) | `regression/r545-run.log` |
| `qubes-core-admin-client#546` (`sec:low`) | still reproduces on main | Case A truncates dom0 `canary-a` (1984 -> 512 B); Case B copies dom0 `canary-b` into template root volume first 1 MiB (`YES`) | `regression/546/f01-r44-before.log` |
| `qubes-app-linux-usb-proxy#66` (`bug:mid`) | still reproduces on main | `:zz0101:` breaks `qvm-usb list` and `qvm-start` with `ProtocolError: Invalid characters in interface encoding` | `regression/u66/f01-r44-stock.log` |
| `qubes-core-admin-linux#254` (`sec:mid`) | still reproduces on main | Dom0 rpmdb trusts R4.3 release + unstable keys; stand-in UpdateVM (`sys-firewall`) got older R4.3 and R4.3-unstable RPMs accepted (`exit 0`) | `regression/254/run.log` |
| `qubes-core-admin-linux#255` (`sec:mid`) | still reproduces on main (mechanism inputs) | Dom0 has `system.devices` (`use_devicesfile=1`), `90qubes-udev/module-setup.sh` (`main`) omits it, both R4.4 initramfs images have `0` copies (two-disk boot not re-run) | `regression/255/check255-r44.log` |

## 5. Lab notes and tracker-only observations

- **Host load & boot timeouts:** under ~60% L0 CPU steal on `aws4`, the initrd's default 90 s timeout can expire on the LUKS disk, and HVM qubes (`sys-net`) can stall at APIC symmetric I/O setup. `LAB.md` documents the GRUB `systemd.default_device_timeout_sec=900` workaround and `/srv/e2e/scripts/unlock-wait-r44dev.py` was updated to retry every 30 s (up to 40 times) and probe `hvc1` after the first send.
- **Initial setup abort:** when `sys-usb` failed to start during initial setup (60 s default `qrexec_timeout` vs slow nested HVM boot), setup stopped and skipped starting `sys-whonix` and setting `default_dispvm` without noting those skipped steps in the error dialog (`findings.json` `EXP-U34-obs-01`, tracker-only).
- **R4.3 repo/key leftovers:** `fedora-44-xfce` on the devel ISO still enables `qubes-r4.repo` next to `qubes-devel-vm.repo`, and dom0's rpmdb trusts the R4.3 release, R4.3 unstable, and community-template keys (`EXP-U34-obs-02`).
- **Cleanup:** `u34` QEMU stopped, `dom0-mux@u34` stopped, overlay `/srv/e2e/u34/vm/u34.qcow2` and 8.1 GB ISO removed, `aws2` scratch clones and `localhost/exp-u34-f44` image removed. Base image `/srv/e2e/base/base-r44dev-20261214.qcow2` (`0444`, unchanged since save) and `/srv/e2e/scripts/r44dev/` helpers remain for dependent lanes (another lane already attached an overlay to the base image at 17:06 UTC).

## 6. Provenance (models)

Install-source verification, lab installation, bring-up, base-image creation, XSA checks, and regression runs executed on `anthropic/claude-opus-5-5`. Final log audit, `#704` new-connection verification (`diag-704-c`, `s704-dbg`), lab teardown/cleanup, and final internal lane summaries (`regression/README.md`, `LAB.md`, `SUMMARY.md`, `findings.json`, `covered-clean.md`) executed on `ai-gateway/gemini/gemini-4-neon` under refusal fallback (internal lane files only; nothing submitted or published).

## Files

`LAB.md`, `SUMMARY.md`, `findings.json`, `covered-clean.md`, `PROGRESS.md`, `STATUS`, `install-sources/`, `bringup/`, `image/`, `xsa/`, `regression/`. No `proof-for-publish/` (no new upstream submission from this lane).
