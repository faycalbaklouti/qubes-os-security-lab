# Security and Publication Policy

This repository publishes verified security findings, step-by-step reproduction traces, defensive workarounds, and tested patches openly so Qubes OS users and maintainers can assess real impact and apply mitigations immediately.

## Scope & Hygiene

- Each published finding is paired with source-verified `file:line` citations, honest proof-level labels (live `tcpdump` / live `dom0` / ASan+UBSan / static review), and, where one exists, a tested patch or a workaround. Withdrawn patches and the reasons are listed in [`patches/WITHDRAWN.md`](patches/WITHDRAWN.md).
- Nothing in this repository has been reported to the Qubes security team. As of 30 November 2026 no finding meets that bar: a demonstrated security vulnerability, or exact steps that let the team verify the claim (see the [README](README.md)).
- Claims that do not survive hostile verification are transparently documented as refuted or downgraded in [`verification/`](verification/).
- Credentials, API keys, SSH private keys, and private host access material are never stored or committed in this repository.
