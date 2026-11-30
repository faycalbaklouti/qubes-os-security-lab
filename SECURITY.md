# Security and Publication Policy

This repository publishes verified security findings, step-by-step reproduction traces, defensive workarounds, and tested patches openly so Qubes OS users and maintainers can assess real impact and apply mitigations immediately.

## Scope & Hygiene

- Every published finding is paired with source-verified `file:line` citations, honest proof-level labels (live `tcpdump` / live `dom0` / ASan+UBSan / static review), and tested patches or concrete defensive workarounds.
- Claims that do not survive hostile verification are transparently documented as refuted or downgraded in [`verification/`](verification/).
- Credentials, API keys, SSH private keys, and private host access material are never stored or committed in this repository.
