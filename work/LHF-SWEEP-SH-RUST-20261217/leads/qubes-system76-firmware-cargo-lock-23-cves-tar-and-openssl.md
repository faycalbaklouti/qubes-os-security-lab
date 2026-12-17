# Lead: QubesOS/qubes-system76-firmware Cargo.lock pins 23 RustSec CVEs including <email> extraction flaws (used at src/util.rs:38) and 11 <email> CVEs

- **Plausible severity:** Low (not built or shipped in default Qubes OS 4.3 or R4.4 builder configs; high severity only if manually built and installed in `dom0` / an update qube)
- **Detected by:** `cargo audit` (23 vulnerabilities, 12 warnings) and `osv-scanner`
- **Known-finding check:** 0 matches in `/srv/qubes-lab/tracker/advisories/` (newly cloned repo in `repos-added-20261217.txt`).

## Code reference

- Repository: `QubesOS/qubes-system76-firmware` (`master` `b64262e18768`)
- Lockfile: `Cargo.lock` (23 vulnerabilities):
  - `<email>`: `RUSTSEC-2021-0080` (CVSS 7.5: links in archive can create arbitrary directories), `RUSTSEC-2026-0067` (`unpack_in` can chmod arbitrary directories via symlinks), `RUSTSEC-2026-0068` (PAX size header confusion)
  - `<email>`: 11 memory-safety/UAF/OOB CVEs (`RUSTSEC-2024-0357`, `2025-0004`, `2025-0022`, `2026-0463`, `2026-0473`..`0479`)
  - `<email>` (`RUSTSEC-2026-0007` integer overflow in `BytesMut::reserve`), `<email>` (`RUSTSEC-2024-0003`, `2024-0332`, `2026-0258`), `<email>` (`RUSTSEC-2026-0650`, `2026-0659`), `<email>` (`RUSTSEC-2026-0592`), `<email>` (`RUSTSEC-2024-0421`), `<email>` (`RUSTSEC-2024-0019`)
- Usage sites:
  - `src/util.rs:29-47`: `extract()` directly calls `file.unpack_in(&p)?` on firmware `.tar.xz` archives while running as `root` (and `daemon/src/main.rs:16-26` runs with `geteuid() == 0` and `iopl(3)`).
  - `src/lib.rs:226-270`: downloads `tail`, `manifest.json`, and firmware tarballs over HTTPS using `<email>` / `<email>` / `<email>` / `<email>`.

## Data path from the network / update boundary

1. Firmware metadata and archives are fetched over HTTPS from remote servers (before signature/digest verification completes, `<email>`, `<email>`, and `<email>` process untrusted network data).
2. After `tail.digest` verification, `src/util.rs:38` calls `<email>`'s `file.unpack_in(&p)?` as `root` to extract files onto the EFI System Partition / firmware cache.

## Threat-model placement

- **Attacker & controlled input:** Network MITM / compromised firmware CDN (pre-verification TLS/HTTP2 parsing via `openssl`/`h2`/`bytes`), or compromised signing key / locally cached archive reaching `tar::unpack_in`.
- **Boundary crossed:** Untrusted network / firmware archive -> `root` (with `iopl(3)`) in the host/dom0 running `system76-firmware-daemon`.
- **Precondition (critical scope caveat):** `qubes-system76-firmware` is **not** included in `qubes-builderv2/example-configs/qubes-os-r4.3.yml` or `qubes-os-main.yml`. Verify whether it is archived/unmaintained in the QubesOS org before proposing any upstream PR.

## Minimal defensive reproduction idea

1. Run `cargo audit -f Cargo.lock` on `QubesOS/qubes-system76-firmware` to reproduce all 23 RustSec advisories.
2. Check QubesOS packaging repositories/mirrors to confirm whether any RPM/DEB is still published from this repository; if still active, refresh `Cargo.lock` (and upstream `pop-os/system76-firmware`) to patched versions of `tar`, `openssl`, `bytes`, `h2`, `serde_json`, and `url`, or archive the repo if unused.
