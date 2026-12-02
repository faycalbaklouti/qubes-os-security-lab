# Standing Workspace Rules — Qubes OS 4.3.2 Security Audit, Live AWS Lab & Remediation

Every agent, subagent, and DAG node working in `/home/user` or `/srv/qubes-lab` MUST enforce ALL of the following standing instructions from the user until the work is finished:

## 1. Compute, Memory & Disk Hygiene (NEVER OOM / NEVER Fill `/tmp`)
- **Offload ALL heavy compute, memory, and disk work to remote AWS:** the lab host (an `m8i.8xlarge` instance: 32 vCPU / 128 GiB RAM / 300 GB gp3, `/srv/qubes-lab/`). Never touch the other, pre-existing AWS instance.
- **Protect the local Qubes dispVM:** Local `/tmp` is a **1.0 GiB tmpfs** and RAM is **~4.4 GiB**. NEVER write large artifacts, clones, builds, or logs locally; keep `/tmp` usage minimal (<10%) and monitor `free -h` / `df -h /tmp` so local processes NEVER OOM.
- **Never bulk-clean shared temporary space:** `/tmp/opencode` is shared by multiple sessions. Do not run wildcard or recursive deletes there (including `rm -f *.py *.sh *.txt`). Give each task its own directory, preferably under `/srv/qubes-lab/runs/` on AWS; inspect exact target paths and remove only files that task created. Preserve unrelated work and report accidental loss immediately rather than assuming it can be recovered.
- **Full Remote Qubes OS 4.3.2 Test Environment:** Keep the Qubes OS 4.3.2 lab (last recorded Xen `4.19.6-6`; verify versions afresh) running inside KVM on AWS. Drive dom0 via `/srv/qubes-lab/scripts/dom0-exec.py` and a verified transport. If `hvc1` and SSH-over-virtio-serial fail, preserve the VM and mark live testing **blocked**; do not claim new live results or reset it merely to obtain one. Kernel-panic tests belong only in a throwaway guest/NetVM pair, never shared dom0 or important system qubes.

## 2. Subagent Model Routing & Concurrency
- **NEVER use OpenRouter.** Route strictly to direct providers:
  - `anthropic/claude-fable-5-2` (`architect` / `artistry`) — primary deep security auditor & adversarial verifier
  - `anthropic/claude-opus-5-5` (`unspecified-high`) — implementation, patching, and verification
  - Direct `google/gemini-4-carbon` / `google/gemini-4-neon` (category `gemini-carbon` in `/home/user/.omo/omo.jsonc`) — additional deep security analysis / exploit-gym-class verification
  - Avoid OpenAI categories (`deep-high`, `deep-low`) for security prompts due to Daybreak refusals.
- **High concurrency approved (`32`):** `/home/user/.omo/omo.jsonc` sets `task.default_concurrency = 32`, `global_concurrency = 32`, `residency_max_children = 32`, `dag.max_runs_per_session = 32`.
- **A model refusal is not a successful review:** Record a refused direct Fable or Gemini adversarial review as incomplete; direct Opus/Gemini can assist but cannot be falsely reported as the required Fable + Gemini pair. Never fall back to OpenRouter.
- **Autonomy (`all authorized dont ask`):** Do not stall for routine confirmations; take safe, verified defaults and keep moving.

## 3. Code Freshness, Scope & Adversarial Verification
- **Audit latest upstream code & fully updated Qubes OS (`latest` + `security-testing`):** Verify **every audited repository** under `/srv/qubes-lab/repos/` against its current upstream default branch, and confirm the live Qubes OS 4.3.2 `dom0` plus relevant VM templates have current **latest + `security-testing`** packages before finalizing any new live reproduction. If dom0 is unreachable, package freshness is **unverified**, not implicitly current.
- **Include NetVM / VPN / Whonix leak surfaces:** Audit both upstream Qubes OS networking/firewall (`qubes-core-agent-linux/network/`, `qubesagent/firewall.py`), `sys-whonix` (`qubes-core-admin-addon-whonix`, `whonix-firewall`, `qubes-app-linux-tor`), AND the most popular Qubes OS Forum NetVM guides sorted by views (`https://forum.qubes-os.org/c/guides/14?ascending=false&order=views`).
- **Adversarially challenge EVERY claim and patch:** Run skeptical adversarial verifier subagents on capable direct models (`anthropic/claude-fable-5-2` and direct `google/gemini-4-carbon`) to actively try to refute/downgrade findings, verify threat-model placement, and catch patch regressions. A refused or failed verification does **not** clear this bar.
- **Keep evidence types separate:** A live pre-fix effect, a source-bound pre/post test, an isolated model, binary disassembly, and a patch dry-run are not interchangeable. No model is a live PoC, no application-only patch is a deployed fix, and a baseline-only post-fix log does not prove a negative. Do not claim unassisted exploitation when the lab assisted; publish original traces and visible corrections.
- **Strict verification, reproducible PoCs, & code discipline:**
  - Every patch must be minimal, committed cleanly on `fix/security-hardening` (`GIT_MASTER=1`, `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>`), exported to `/srv/qubes-lab/patches/<repo>.patch`, and proven with **pre-fix failing -> post-fix passing** deterministic tests (`-Wall -Wextra -Werror -fsanitize=address,undefined` for C, `pytest` for Python, `sh -n`/`bash -n` for shell, live `nft -c -f -` / dom0 verification where applicable).
  - Never suppress compiler warnings, skip failing tests, invent findings, or commit secrets (cloud and GitHub credential files, SSH private keys).
  - Provide **real, executable PoCs** that genuinely reproduce each security issue (for IP/DNS leaks, actually triggering and observing leaked packets/HTTP/DNS traffic before mitigation, then proving zero leak after), alongside easy **"Am I affected?"** checks, **immediate workarounds**, and **post-mitigation verify commands** so users can confirm real impact on their own system. Never substitute static code greps for a PoC.

## 4. Public GitHub Publication & Most-Critical-First File Organization
- **Claim bar for everything on the GitHub repo (user rule, 2026-11-30):** "Please do not attempt to contact the Qubes security team unless you can demonstrate an actual security vulnerability or unless the team will be able to take reasonable steps to verify your claims." Apply the same bar when claiming anything on the repo: publish a security vulnerability only when it was demonstrated end to end (live trace with a binary before/after observable) or when the text gives exact verification steps with the expected output that prove exactly what is claimed. Never state impact beyond what was demonstrated or verified; otherwise remove the claim or publish only the verifiable fact, marked "no security impact demonstrated". Retract refuted claims visibly. Do not contact the Qubes security team unless this bar is met.
- **Repository:** `https://github.com/faycalbaklouti/qubes-os-security-lab` (publish all verified advisories, patches, evidence, workarounds, and QSB supporting material directly on GitHub; run a secret regex scan before every `git push`).
- **Most-critical-first browsability & plain English:**
  - Write all reports, advisories, workarounds, and summaries in **simple, plain, human-readable English** — avoid cryptic IDs, jargon, or dense phrasing. Explain what breaks and how a normal Qubes OS user is affected in one clear sentence.
  - Include **clean verbatim console traces** (and `.cast` asciinema recordings) from the live AWS Qubes OS 4.3.2 (`latest + security-testing`) tests showing real `tcpdump` leaked packets before mitigation and zero leaked packets after.
  - Root `README.md` MUST open immediately with ranked tables (**most important real issues first**) showing **How It Was Proven**, **Plain-English Impact**, **Advisory**, and **Verified Fix**.
  - Prefix all advisory filenames with severity rank (`01-HIGH-...`, `02-HIGH-...`, `03-MEDIUM-...`) so GitHub's directory view ALWAYS puts the most critical real issues at the top.
- **Official Qubes Threat-Model Folder Sorting:**
  1. `advisories/01-in-qubes-threat-model-qsb/` — **STRICT QSB BAR:** ONLY realistically exploitable issues with clear, demonstrated real-world impact in **common Qubes OS installations** that survived hostile adversarial verification (`anthropic/claude-fable-5-2` + `google/gemini-4-carbon`). NEVER publish unexploitable, synthetic-only, dom0-self-inflicted, or unrealistic issues as QSBs.
  2. `advisories/02-outside-threat-model-worth-fixing/` — Defense-in-depth / hardening / intra-VM / dom0-local / stability bugs still worth fixing upstream (explicitly labeled non-QSB).
  3. `advisories/03-community-vpn-guides-leaks/` — Popularity-ranked Qubes Forum VPN/NetVM guide leak audits & fail-closed reference configs.
  4. `advisories/WORKAROUNDS.md` — Immediately deployable workarounds with easy "Am I affected?" self-check commands, verified PoCs, and post-mitigation verification checks for Qubes OS 4.3.2 administrators.

## 5. OmO Memory & Continuity
- Keep `/home/user/.omo/omo.jsonc` memory active (`memory.recall.enabled: true`, `memory.reflection.trigger: { on_compaction: true, step_count: 15 }`).
- Keep `skills/qubes-security-audit/SKILL.md`, `system/human.md`, and `system/boundaries.md` in sync with new user constraints **if those files are present**; do not invent missing files.
