# Security and Publication Policy

> **⚠️ CONFIDENTIALITY & AI-INFERENCE EXPOSURE WARNING:**
> Because this security audit was executed using commercial and third-party AI model APIs, **all vulnerability information, source analysis, reproduction details, and patches in this repository have likely already been exposed to OpenRouter and its downstream inference providers, DeepSeek, Google, OpenAI, and Anthropic.** There is **absolutely no confidentiality guarantee** for any finding discovered in this audit. For that reason, all verified findings, immediate user workarounds, and minimal defensive patches are published openly here so Qubes OS, Xen, Linux, and QEMU users and maintainers can apply mitigations immediately.

This repository publishes verified security findings, step-by-step reproduction traces, defensive workarounds, and tested patches openly so Qubes OS, Xen, Linux kernel, and QEMU users and maintainers can assess real impact and apply mitigations immediately.

## Why Everything Is Published Openly

- **Zero confidentiality across AI inference providers:** Every discovery, verification pass, and patch generation step ran through external LLM APIs (including OpenRouter and its inference providers, DeepSeek, Google, OpenAI, and Anthropic). Treating any finding as embargoed or secret after it has traversed third-party inference infrastructure would leave users and maintainers at a disadvantage relative to anyone with access to provider logs.
- **Immediate defensive utility:** Every published advisory includes copy-paste **"Am I affected?"** checks, **zero-rebuild workarounds** where available ([`advisories/WORKAROUNDS.md`](advisories/WORKAROUNDS.md)), **non-weaponized defensive verification harnesses** ([`reproducers/`](reproducers/README.md)), and **minimal verified upstream patches** ([`patches/fourth-pass/`](patches/fourth-pass/README.md) and [`patches/third-pass/`](patches/third-pass/README.md)).

## Scope & Hygiene

- Each published finding is paired with source-verified `file:line` citations, honest proof-level labels (live `dom0` / live `tcpdump` / live `objdump` / ASan+UBSan+TSan / Xvfb), and, where one exists, a tested patch and workaround. Withdrawn first-pass patches and the reasons are listed in [`patches/WITHDRAWN.md`](patches/WITHDRAWN.md).
- Upstream issue filings (`QubesOS/qubes-issues` `#11315`–`#11331`) and upstream security notifications (`security@xenproject.org`, `security@kernel.org`, `secalert@redhat.com`, `security@qubes-os.org`) are tracked in [`README.md`](README.md).
- Claims that do not survive hostile verification are transparently documented as refuted, downgraded, or scope-bounded in [`verification/adversarial-review/09-fourth-pass-memory-corruption-ledger.md`](verification/adversarial-review/09-fourth-pass-memory-corruption-ledger.md), [`08-third-pass-deep-hunt-ledger.md`](verification/adversarial-review/08-third-pass-deep-hunt-ledger.md), and [`07-second-pass-hostile-review.md`](verification/adversarial-review/07-second-pass-hostile-review.md).
- Credentials, API keys, SSH private keys, and private host access material are never stored or committed in this repository.
