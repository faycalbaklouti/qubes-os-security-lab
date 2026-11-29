# Standing Workspace Rules — Qubes OS 4.3.2 Security Audit, Live AWS Lab & Remediation

Every agent, subagent, and DAG node working in `/home/user` or `/srv/qubes-lab` MUST enforce ALL of the following standing instructions from the user until the work is finished:

## 1. Compute, Memory & Disk Hygiene (NEVER OOM / NEVER Fill `/tmp`)
- **Offload ALL heavy compute, memory, and disk work to remote AWS:** `<redacted-ip>` (`<aws-resource-id>`, `m8i.8xlarge`, 32 vCPU / 128 GiB RAM / 300 GB gp3, `/srv/qubes-lab/`, SSH key `/home/user/.ssh/qubes-aws-ed25519`). Never touch pre-existing AWS instance `<aws-resource-id>` (`g7.2xlarge`).
- **Protect the local Qubes dispVM (`disp4869`):** Local `/tmp` is a **1.0 GiB tmpfs** and RAM is **~4.4 GiB**. NEVER write large artifacts, clones, builds, or logs locally; keep `/tmp` usage minimal (<10%) and monitor `free -h` / `df -h /tmp` so local processes NEVER OOM.
- **Full Remote Qubes OS 4.3.2 Test Environment:** Keep full Qubes OS 4.3.2 (`Xen 4.19.5`, `sys-net`, `sys-firewall`, `sys-whonix`, `personal`, `vault`) running inside KVM on AWS and drive dom0 via `/srv/qubes-lab/scripts/dom0-exec.py` over `/srv/qubes-lab/vm/hvc1.sock`.

## 2. Subagent Model Routing & Concurrency
- **NEVER use OpenRouter.** Route strictly to direct providers:
  - `anthropic/claude-fable-5-2` (`architect` / `artistry`) — primary deep security auditor & adversarial verifier
  - `anthropic/claude-opus-5-5` (`unspecified-high`) — implementation, patching, and verification
  - Direct `google/gemini-4-carbon` / `google/gemini-4-neon` (category `gemini-carbon` in `/home/user/.omo/omo.jsonc`) — additional deep security analysis / exploit-gym-class verification
  - Avoid OpenAI categories (`deep-high`, `deep-low`) for security prompts due to Daybreak refusals.
- **High concurrency approved (`32`):** `/home/user/.omo/omo.jsonc` sets `task.default_concurrency = 32`, `global_concurrency = 32`, `residency_max_children = 32`, `dag.max_runs_per_session = 32`.
- **Autonomy (`all authorized dont ask`):** Do not stall for routine confirmations; take safe, verified defaults and keep moving.

## 3. Code Freshness, Scope & Adversarial Verification
- **Audit latest upstream code & fully updated Qubes OS (`latest` + `security-testing`):** All 21 cloned repositories under `/srv/qubes-lab/repos/` track latest upstream `main`/`master` HEAD, AND the live AWS Qubes OS 4.3.2 test environment (`dom0` + VM templates) MUST be updated with **latest + `security-testing`** repositories (`qubes-dom0-security-testing`, `qubes-vm-*-security-testing`) before finalizing live reproductions so we never report already-patched bugs.
- **Include NetVM / VPN / Whonix leak surfaces:** Audit both upstream Qubes OS networking/firewall (`qubes-core-agent-linux/network/`, `qubesagent/firewall.py`), `sys-whonix` (`qubes-core-admin-addon-whonix`, `whonix-firewall`, `qubes-app-linux-tor`), AND the most popular Qubes OS Forum NetVM guides sorted by views (`https://forum.qubes-os.org/c/guides/14?ascending=false&order=views`).
- **Adversarially challenge EVERY claim and patch:** Run skeptical adversarial verifier subagents on capable models (`anthropic/claude-fable-5-2` and direct `google/gemini-4-carbon`) to actively try to refute/downgrade findings, verify threat-model placement, and catch patch regressions.
- **Strict verification, reproducible PoCs, & code discipline:**
  - Every patch must be minimal, committed cleanly on `fix/security-hardening` (`GIT_MASTER=1`, `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>`), exported to `/srv/qubes-lab/patches/<repo>.patch`, and proven with **pre-fix failing -> post-fix passing** deterministic tests (`-Wall -Wextra -Werror -fsanitize=address,undefined` for C, `pytest` for Python, `sh -n`/`bash -n` for shell, live `nft -c -f -` / dom0 verification where applicable).
  - Never suppress compiler warnings, skip failing tests, invent findings, or commit secrets (`/home/user/aws`, `/home/user/ghub`, SSH private keys).
  - Provide **verified PoCs**, **easy "Am I affected?" self-check commands**, **immediate workarounds**, and **post-mitigation verify commands** for every finding and VPN/Whonix leak so users can assess real impact on their own system and confirm their mitigation took effect.

## 4. Public GitHub Publication & Most-Critical-First File Organization
- **Repository:** `https://github.com/faycalbaklouti/qubes-os-security-lab` (publish all verified advisories, patches, evidence, workarounds, and QSB supporting material directly on GitHub; run a secret regex scan before every `git push`).
- **Most-critical-first browsability:**
  - Root `README.md` MUST open immediately with ranked tables (**HIGH -> MEDIUM -> LOW**) showing **Proof Level** (`LIVE QUBES 4.3.2 CONFIRMED`, `ASAN/UBSAN CONFIRMED`, `PYTEST/GNUPG CONFIRMED`, `HARNESS/SOURCE CONFIRMED`), **1-line Real-World Impact**, **Advisory link**, and **Verified Patch link**.
  - Prefix all advisory filenames with severity rank (`01-HIGH-...`, `02-HIGH-...`, `03-MEDIUM-...`) so GitHub's directory view ALWAYS puts the most critical real issues at the top.
- **Official Qubes Threat-Model Folder Sorting:**
  1. `advisories/01-in-qubes-threat-model-qsb/` — Cross-qube / untrusted-qube -> dom0, vault, global clipboard, firewall fail-open, or Tor/Whonix isolation breaches qualifying for official QSBs.
  2. `advisories/02-outside-threat-model-worth-fixing/` — Intra-VM root/non-root bugs (outside Qubes's standard passwordless-root VM boundary), dom0-local admin/XML/boot/suspend bugs, and backup/update tooling defects still worth fixing upstream.
  3. `advisories/03-community-vpn-guides-leaks/` — Popularity-ranked Qubes Forum VPN/NetVM guide leak audits & fail-closed reference configs.
  4. `advisories/WORKAROUNDS.md` — Immediately deployable workarounds with easy "Am I affected?" self-check commands, verified PoCs, and post-mitigation verification checks for Qubes OS 4.3.2 administrators.

## 5. OmO Memory & Continuity
- Keep `/home/user/.omo/omo.jsonc` memory active (`memory.recall.enabled: true`, `memory.reflection.trigger: { on_compaction: true, step_count: 15 }`).
- Keep `skills/qubes-security-audit/SKILL.md`, `system/human.md`, and `system/boundaries.md` in sync with any new user constraints.
