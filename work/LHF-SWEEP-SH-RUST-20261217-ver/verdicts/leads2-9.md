# Leads 2-9: verdicts

Each section names the decisive evidence file under `raw/`. None of these leads meets the claim bar. Duplicate search: no issue or PR of ours covers any of them (`raw/dup-check.log`; the stubdom and notification-proxy hits there are unrelated items).

## Lead 2: securedrop-client `Cargo.lock` <email>, <email>, <email>

**Refuted** as a security issue (tier: source read at `72630be6`, `raw/lead2-6-securedrop-source.log`). The pins are as the finder says. `securedrop-proxy` handles exactly one request per qrexec call and exits (`main.rs:329-330`, service file is `/usr/bin/securedrop-proxy`). So a compromised sd-app that sends a nested `blob:` `path_query` only crashes the process serving its own request. It already decides which requests go out, so the crash gives it nothing. A compromised server or Tor path that slows `h2` can deny service anyway. The tokio item is an unsoundness warning for `AsyncFd::new`, not a reachable bug. The `url` crash was not reproduced. Tracker note: lockfile refresh, no impact.

## Lead 3: qubes-vmm-xen-stubdom-linux libusb 1.0.23 and busybox 1.38.0

**Downgraded** to dependency hygiene, `bug:low`, tracker only (tier: source and manifest read at `33cfacfd`, equal to upstream main; `raw/lead3-stubdom-source.log`, `lead3-stubdom-extra.log`, `lead3-7-extra.log`). libusb 1.0.23 is linked into QEMU in the `full` stubdomain (`Makefile.stubdom:29`), and upstream is at v1.0.30. That libusb parses descriptors only for a USB device the user attaches to that HVM (`qusb.sh` adds a `usb-host` device). The worst case the advisories describe is a NULL dereference or a 1-byte over-read in that HVM's own device model. That stops one HVM, which the same device can already talk to directly, and crosses no boundary. The CVE details were not checked against libusb's own changelog. The BusyBox applets the lead names are not run on guest data. `mount /dev/xvdd` mounts the dom0-provided kernel volume with no `LABEL=`, and `cpio` appears only in the build script `rootfs/gen:148`. Tracker note: bump libusb with the next stubdom update.

## Lead 4: rust-vmm-xen `retry_paged_pages()` past-the-end index

**Downgraded**: a real memory-safety bug, but in code no Qubes release builds, behind a trigger Qubes doesn't produce. `bug:low`, tracker only (tier: source read plus a hand trace; not run; `raw/lead4-rust-vmm-xen-source.log`, `lead4-5-shipping-and-privcmd.log`, `lead1-udev/lead1-4-upstream-source.log`). Trace with `pages=2, err=[-ENOENT, 0]`: the second outer pass leaves the scan with `i == pages` and issues `MMAPBATCH_V2` with `arr+pages` and `err+pages`. Linux `privcmd_ioctl_mmap_batch` then reads one `u64` past `arr` (`gather_array`, line 510) and zeroes 4 bytes past `err` (`clear_user`, line 521), before the VMA check rejects the address with `EINVAL` (line 529-533). The finder's "kernel writes the status code" is slightly off: the write is the zeroing, and the call then fails. The same loop is on QubesOS/rust-vmm-xen `main` and on rust-vmm/xen `main`. No builder config builds it (`grep` found nothing in `qubes-builderv2/example-configs`). `-ENOENT` here means a paged-out guest frame, which needs Xen memory paging, and Qubes doesn't use that. The `map_resource` cleanup and leak points are resource leaks on error paths only.

## Lead 5: qubes-vhost-frontend `xfm.rs` `&self -> &mut ioreq`, vCPU index

**Refuted** as a security issue. It is a soundness lint in unshipped WIP code; tracker only (tier: source read at `xenbus` `2df70bc8`, `raw/lead5-vhost-frontend-source.log`). The repository has no `main` branch, only `xenbus`, and no builder config uses it. One mapped page holds 128 `ioreq` slots, which matches Xen's HVM vCPU limit, and the vCPU count comes from the domain's configuration set by dom0, not from the guest. `mut_from_ref` is a real Rust aliasing concern for memory Xen shares, worth fixing before it ships, but no guest-triggered effect is shown.

## Lead 6: securedrop-client app <email> array validation memory

**Refuted** as a security issue (tier: source read, `raw/lead2-6-securedrop-source.log`). `seen_by: z.array(UUIDSchema)` parses server metadata, so the attacker is the SecureDrop server or `sd-proxy`. That party can already stop the client from working by sending nothing or garbage. Memory growth in sd-app gives it no new capability. Not reproduced. Tracker note: bump zod.

## Lead 7: qubes-notification-proxy `archlinux/Cargo.lock`, nixos-qubes lockfile

**Refuted** (tier: packaging read, `raw/lead7-notification-proxy-source.log`, `lead3-7-extra.log`). The Arch package built from that lockfile installs only `qubes-notification-proxy-client`, which runs in the guest, the attacker's own side. The dom0 `qubes-notification-proxy-server` is built by the RPM spec with Fedora's packaged crates (`%cargo_generate_buildrequires`), not from this lockfile. nixos-qubes packages the same guest side. "Unmaintained bincode" and the unsoundness warnings are not vulnerabilities in this use.

## Lead 8: qubes-system76-firmware `Cargo.lock` (tar 0.4.35, openssl 0.10.61)

**Refuted** as an issue for Qubes users (tier: source and packaging read, `raw/lead8-system76-source.log`). It isn't in any builder config, and the fork's last commit is a pop-os merge from 2024-01-09, so no Qubes release ships it. `unpack_in` runs only on an archive that passed the digest check against the downloaded manifest, so reaching the tar advisories needs System76's own update chain to be compromised. Tracker note: stale fork, not shipped.

## Lead 9: maqp/tfc pinned cryptography 46.0.6, urllib3, certifi, idna

**Downgraded** to dependency hygiene in a third-party tool, tracker only (tier: manifest read at `ab76f2d8`, `raw/lead9-tfc-source.log`). The pins are as stated, and TFC uses `cryptography` for X448 (`x448.py:19`). Nothing shows that the bundled-OpenSSL advisory reaches X448, or that the relay-side urllib3 and certifi items reach anything an attacker controls. No PoC. If anyone files it, it belongs with TFC's maintainer as a pin bump.
