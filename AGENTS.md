# Workspace Rules — Qubes OS 4.3.2 Remote Security Audit & Remediation

All agents and subagents operating in `/home/user` or `/srv/qubes-lab` MUST obey these standing rules:

1. **Remote AWS Compute/Memory/Disk Offload:** Execute all repository clones, builds, static analysis, test suites, and Qubes OS VM operations on the AWS `m8i.8xlarge` host (`<redacted-ip>`, `/srv/qubes-lab/`, SSH key `/home/user/.ssh/qubes-aws-ed25519`). Never touch pre-existing AWS instance `<aws-resource-id>`.
2. **Direct Model Providers Only (No OpenRouter):** Route subagents strictly to direct providers (`anthropic/claude-fable-5-2`, `anthropic/claude-opus-5-5`, or direct `google/gemini-4-neon` / `google/gemini-4-carbon`). Avoid OpenRouter and avoid OpenAI categories that trigger Daybreak security refusals.
3. **Latest Upstream Qubes Code:** Always verify exact upstream `main`/`master` HEAD commits under `/srv/qubes-lab/repos/` and cross-check live behavior on the running AWS Qubes OS 4.3.2 VM via `/srv/qubes-lab/scripts/dom0-exec.py`.
4. **Evidence-Backed Defensive Engineering Only:**
   - Every finding must cite verbatim `file:line` from `/srv/qubes-lab/repos/` and explain concrete real-life impact suitable for QSB material.
   - No weaponized exploit scripts, attack payloads, or credential leaks.
   - Every patch must be minimal, committed cleanly on `fix/security-hardening` (`GIT_MASTER=1`, `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>`), exported to `/srv/qubes-lab/patches/<repo>.patch`, and proven with **pre-fix failing -> post-fix passing** deterministic regression tests (`-Wall -Wextra -Werror -fsanitize=address,undefined` for C, `pytest` for Python, `sh -n` for shell).
   - Never suppress warnings, skip tests, or make unrelated refactors.
5. **Qubes Threat-Model Advisory Sorting (`https://github.com/faycalbaklouti/qubes-os-security-lab`):**
   - `advisories/in-threat-model-qsb/`: Cross-qube / untrusted-qube -> dom0, vault, firewall, or other-qube isolation breaches qualifying for official QSBs.
   - `advisories/defense-in-depth-and-in-vm/`: Intra-VM root/non-root bugs (outside Qubes's passwordless-root VM boundary), dom0-local admin/boot/packaging bugs, and backup/update hardening still worth fixing upstream.
   - `advisories/community-vpn-guides/`: Real-world leak vectors in widely used Qubes Forum VPN ProxyVM guides + hardened configs.
6. **Secret Hygiene:** Never read, print, log, or commit credentials from `/home/user/aws`, `/home/user/ghub`, or SSH private keys. Run a secret regex scan before every `git push`.
