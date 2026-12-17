# TFC pins Python dependencies that have published advisories [bug:low]

TFC pins versions of urllib3, cryptography, certifi and idna that have published advisories. Only the urllib3 streaming advisories apply to how TFC uses these libraries. They cost memory on the Relay, which TFC's design already treats as untrusted, and dependabot PRs for the bumps are already open upstream.

Applies to maqp/tfc `install/requirements.txt` and `install/requirements-relay.txt` at ab76f2d8 (21 Jul 2026).

## Advisories that apply

urllib3 2.6.3 has CVE-2026-44432, CVE-2026-97688 and CVE-2026-97689. In all three, the streaming API can decompress more than the requested chunk. Version 2.7.0 fixes the first one and 2.8.0 fixes the other two. The Relay fetches files and messages from contacts' onion services in 64 KiB chunks, so a contact who runs their own onion service could make the Relay use much more memory than that.

TFC's README says the Networked Computer "is operated under the assumption it can be compromised". This is therefore an availability problem on an untrusted component. TFC's Qubes configuration crosses no qube boundary here either.

## Advisories that don't apply

- cryptography CVE-2026-39892 needs non-contiguous buffers, and TFC passes `bytes`.
- cryptography CVE-2026-69247 to CVE-2026-69249 are in PKCS#7 decryption and X.509 verification, which TFC doesn't use.
- GHSA-537c-gmf6-5ccf points to the OpenSSL advisory of 9 June 2026. Its issues are in PKCS#7 and CMS, QUIC, OCSP stapling, ASN.1 parsing, PKCS#12, CMP, DHX, AES-SIV and AES-OCB. TFC loads only raw X448 and Ed25519 keys and uses no TLS.
- certifi doesn't matter, because the Relay speaks plain HTTP to onion addresses through a `socks5h` proxy.
- idna doesn't matter, because the host names are ASCII onion addresses.
- urllib3 CVE-2026-44431 and CVE-2026-97687 need auth headers or an HTTPS proxy, which TFC doesn't use.
- The werkzeug and setuptools advisories in the same files apply only on Windows or macOS.

## Status

This is dependency hygiene, kept in the tracker. Dependabot opened maqp/tfc#134 for urllib3 2.7.0, #135 for idna 3.15 and #138 for cryptography 48.0.1 in May and June 2026, and all three are still open. Nothing needs sending. No PR proposes urllib3 2.8.0 yet.

Models used: finding by Gemini 4 Neon, verification by Claude Fable 5.1, text by Claude Fable 5.1.
Written with AI assistance.
