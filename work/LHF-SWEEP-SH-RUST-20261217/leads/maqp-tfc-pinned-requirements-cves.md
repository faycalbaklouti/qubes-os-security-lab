# Lead: maqp/tfc installer requirements pin vulnerable cryptography==46.0.6 wheel (GHSA-537c-gmf6-5ccf) and urllib3/certifi/idna

- **Plausible severity:** Low (third-party community tool; requires PyPI wheel installation from the pinned requirements files)
- **Detected by:** `osv-scanner` and `pip-audit`
- **Known-finding check:** 0 matches for `GHSA-537c-gmf6-5ccf`, `PYSEC-2026-36`, or `requirements.txt` dependency CVEs in `/srv/qubes-lab/tracker/advisories/` (Advisory 55 audited TFC Python code, not its pinned PyPI wheels).

## Code reference

- Repository: `maqp/tfc` (`master` `ab76f2d8a829`)
- Manifests:
  - `install/requirements.txt`: pins `cryptography==46.0.6` (`GHSA-537c-gmf6-5ccf`: statically linked vulnerable OpenSSL per OpenSSL advisory `20260609.txt`; `GHSA-p423-j2cm-9vmq` / `PYSEC-2026-36`: non-contiguous buffer overflow on Python >3.11; plus PKCS#7/X.509 advisories `PYSEC-2026-3552..3554`).
  - `install/requirements-relay.txt`: pins `cryptography==46.0.6`, `urllib3==2.6.3` (`PYSEC-2026-141/142/4175/4176/4177`), `certifi==2026.2.25` (`PYSEC-2026-4320`: compromised emSign root CA), `idna==3.11` (`PYSEC-2026-215`).
- Usage: `src/common/crypto/algorithms/x448.py:19` imports `cryptography.hazmat.primitives.asymmetric.x448` directly for cross-qube / endpoint key exchange.
- Note on Rust extension: `reed_solomon/Cargo.lock` pins `<email>` (`RUSTSEC-2026-0176`, `RUSTSEC-2026-0177`), which we triaged as **not reachable** because `reed_solomon/src/lib.rs` does not use `PyList`/`PyTuple` `nth`/`nth_back` iterators or `PyCFunction::new_closure`.

## Data path from the other qube / network

1. TFC installs Python dependencies from `install/requirements.txt` (in Transmitter/Receiver qubes) and `install/requirements-relay.txt` (in the network-facing Relay qube).
2. The Receiver and Transmitter qubes pass untrusted X448 public keys received via the Relay / Networked Computer into `cryptography`'s bundled OpenSSL implementation in `x448.py`.
3. The Relay qube runs with pinned `urllib3==2.6.3`, `certifi==2026.2.25`, and `idna==3.11` in its Python environment.

## Threat-model placement

- **Attacker & controlled input:** Remote peer or compromised Relay qube supplying key-exchange or network inputs to TFC qubes installed via PyPI wheels.
- **Boundary crossed:** Network / Relay qube -> Receiver/Transmitter qube crypto library (`cryptography` bundled OpenSSL).
- **Precondition:** Third-party community project installed from PyPI wheels using the pinned `install/requirements*.txt` files (not system distro packages); check OpenSSL advisory `20260609.txt` to verify whether X448 or only other OpenSSL primitives are affected.

## Minimal defensive reproduction idea

1. Run `pip-audit -r install/requirements.txt --disable-pip --no-deps` and `pip-audit -r install/requirements-relay.txt --disable-pip --no-deps` on `maqp/tfc` to reproduce all flagged advisories.
2. Check whether TFC ever passes sliced/non-contiguous buffers (`GHSA-p423-j2cm-9vmq`) or affected OpenSSL primitives to `cryptography`, and bump `cryptography` (>= 48.0.1), `urllib3`, `certifi`, and `idna` in `install/requirements*.txt`.
