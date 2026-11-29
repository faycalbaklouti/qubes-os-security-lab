# Security & Disclosure Policy

This repository tracks defensive security research, remote Qubes OS 4.3.2 test environment automation, audit coverage, and verified defensive patches for open-source Qubes OS components.

## Principles
- **Defensive engineering only**: No weaponized exploits, attack payloads, or credential material are stored in this repository.
- **Coordinated vulnerability disclosure**: Any newly discovered high-severity unpatched vulnerability impacting live Qubes OS isolation boundaries is held out of public disclosure and prepared for private reporting to the [Qubes Security Team](https://www.qubes-os.org/security/) (`security@qubes-os.org` with PGP) before public details are published.
- **Verifiable fixes**: Every published patch is backed by deterministic unit/regression tests and verification in an isolated Qubes OS 4.3.2 test environment.
