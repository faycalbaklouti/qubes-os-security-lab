# Lead: `maqp/tfc` hard-pins vulnerable `urllib3==2.6.3` and `cryptography==46.0.6` in runtime `requirements*.txt`

- **Plausible severity:** Low-Medium (third-party community Qubes project; outside default Qubes OS threat model, folder `02`).
- **Status:** Unverified static/dependency-audit lead for follow-up verifier lane (not covered in Advisory 55, which addressed sequence-gap OOM in TFC Python code).
- **Triggering static hits:** `pip-audit 2.10.1` against `install/requirements-relay.txt` and `install/requirements.txt`.

## Code references

- `maqp/tfc` at `ab76f2d8a829bdcfe3f3e98373093d60f7cd43e9`:
  - `install/requirements-relay.txt`: SHA-512 hash-pins runtime Relay VM dependencies including `urllib3==2.6.3`, `cryptography==46.0.6`, `certifi==2026.2.25`, and `idna==3.11`.
  - `install/requirements.txt`: SHA-512 hash-pins runtime Transmitter/Receiver VM dependencies including `cryptography==46.0.6`.
  - `src/relay/client/get_files.py:51,94`: `response = session.get(f'http://{onion_pub_key_contact.onion_address}.onion/{url_token}/files', stream=True)` followed by `response.iter_content(...)`.
  - `src/relay/client/get_messages.py:68,74`: `response = session.get(f'http://{onion_pub_key_contact.onion_address}.onion/{url_token}/messages', stream=True)` followed by `response.iter_lines()`.

## Data path

1. TFC installs its Python environment in Qubes VMs strictly from the hash-pinned `install/requirements-relay.txt` (Relay VM) and `install/requirements.txt` (Tx/Rx VMs).
2. The Relay VM connects over Tor to remote contacts' `.onion` HTTP endpoints using `requests` / `urllib3` in streaming mode (`stream=True`).
3. Because `urllib3==2.6.3` is pinned, the streaming client exposes three `urllib3` streaming-API DoS vulnerabilities directly to a malicious contact's `.onion` HTTP server:
   - `CVE-2026-97689` (`PYSEC-2026-4177`, fixed in `2.8.0`): unbounded buffering of chunked transfer-encoding chunk-size lines until `\n` or EOF.
   - `CVE-2026-97688` (`PYSEC-2026-4176`, fixed in `2.8.0`): infinite loop when streaming compressed chunked responses.
   - `CVE-2026-44432` (`PYSEC-2026-142`, fixed in `2.7.0`): streaming decompression resource consumption.
   (Also `CVE-2026-44431` and `CVE-2026-97687`, less applicable to plain HTTP `.onion` requests.)
4. Both requirements files also hard-pin `cryptography==46.0.6`, which carries `CVE-2026-39892` (fixed in `46.0.7`, buffer read past end on non-contiguous Python buffers) and `GHSA-537c-gmf6-5ccf` (fixed in `48.0.1`, OpenSSL vulnerabilities in statically linked wheels), plus X.509/PKCS7 CVEs (`CVE-2026-69247`, `CVE-2026-69248`, `CVE-2026-69249`; TFC imports `X448`, `Ed25519`, and `padding`, not X.509/PKCS7). `requirements-relay.txt` also pins `certifi==2026.2.25` (`PYSEC-2026-4320`, includes revoked `emSign ECC Root CA - G3`) and `idna==3.11` (`CVE-2026-45409`).

## Threat-model placement

- **Who controls the input:** A remote TFC contact operating their own `.onion` server (or a peer who has been added as a contact) serving HTTP responses to the victim's Relay VM.
- **Boundary crossed:** Untrusted remote `.onion` HTTP server -> TFC Relay VM (`Networked Computer` qube).
- **Threat-model caveat:** In TFC's own threat model, the Relay VM (Networked Computer) is already treated as untrusted for confidentiality and availability (cannot compromise Transmitter/Receiver plaintext), so the streaming `urllib3` bugs are Relay-VM availability/DoS issues rather than an isolation break across Qubes VMs. Still, `get_files.py:82` explicitly attempts to enforce a hard memory cap (`load_bounded_response_bytes`), which the pinned `urllib3==2.6.3` streaming bugs undermine.

## Minimal verification idea (defensive)

1. In an isolated Python venv built with `urllib3==2.6.3` and `requests==2.33.1`, run a local loopback HTTP server returning a chunked-compressed response or an oversized chunk-size header against `load_bounded_response_bytes()` in `src/relay/client/get_files.py` (with a tight memory/CPU ulimit) to confirm whether `CVE-2026-97688` / `CVE-2026-97689` hangs or bypasses `RelayLimits.MAX_FILE_SIZE` before upgrading `urllib3` to `>=2.8.0`.
2. Check whether any TFC call into `cryptography` passes non-contiguous buffer slices (`CVE-2026-39892`) or relies on wheel OpenSSL primitives affected by `GHSA-537c-gmf6-5ccf`.
3. **Defensive remediation direction:** Update the hash-pinned versions in `install/requirements.txt` and `install/requirements-relay.txt` to `urllib3>=2.8.0`, `cryptography>=50.0.0`, `certifi>=2026.10.18`, and `idna>=3.15` (and `Werkzeug>=3.1.9`, `setuptools>=84.1.0`).
