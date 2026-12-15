# Deep Security Audit — Uncovered Qubes OS Territories (12 Dec 2026)

Goal: protect Qubes OS security at every boundary by auditing the real shipped dependencies, runtime interactions, and
cross-component compositions that earlier single-repo QubesOS passes did not cover.

## Hard rules
1. **Real shipped R4.3.2 code first:** check the exact RPM/package versions installed on `perf3bm` (`ssh perf3bm`, read-only
   for queries; follow `BRIEF.md` lock rules for any live test) or inside real R4.3.2 templates (`fedora-44-xfce`,
   `debian-13-xfce`, `whonix-18`), and inspect the exact upstream source / SRPMs on `ssh aws2` (build-only, 16 vCPU) or
   `ssh aws3` / `ssh aws4` (32 vCPU, 123 GiB, `/dev/kvm`). Keep local `/tmp` scratch under 20 MB.
2. **Never duplicate existing findings:** before digging deep or writing up a bug, grep `/srv/qubes-lab/tracker` on AWS
   (`advisories/`, `proofs/`, `docs/`) and check upstream GitHub/Bugzilla/CVEs to confirm it is genuinely NEW (or a real
   unfixed variant / regression).
3. **Strict Qubes OS threat model & zero noise:** every security finding MUST identify:
   - a realistic untrusted attacker (compromised AppVM, UpdateVM, `sys-net`, `sys-firewall`, `sys-usb`, `sys-audio`,
     `sys-gui`, stubdom, external network peer, malicious USB device, untrusted backup/file);
   - an affected real-world Qubes OS 4.3/4.4 configuration (state clearly whether default or opt-in);
   - a real confidentiality, integrity, isolation, or DoS break across a trust boundary.
   DROP dom0-attacking-dom0, root-in-VM attacking the same VM (unless crossing a real privilege boundary like setuid/polkit/
   hypervisor), unreachable dead code, and cosmetic lint. Valid functional/reliability bugs are welcome when framed honestly.
4. **Executable PoCs & honest evidence tiers:** prove every finding with a real executable PoC against the real shipped
   code/binary (ASAN/UBSAN or live VM/qube run; live bare-metal or KVM run preferred where feasible). Keep evidence tiers
   explicit (live bare-metal / nested Qubes / KVM VM / real binary + ASAN harness / source-only — NEVER claim a finding is
   live if it was only run in a harness).
5. **Minimal maintainer-view patches:** for every confirmed finding, read the surrounding codebase as its maintainer would
   (rule 7e) and prepare the smallest general, idiomatic fix, tested before -> after + regression.
6. **Negative results matter (eliminate uncertainty):** write `covered-clean.md` listing every component, package version,
   file/function, and attack path you audited that held up cleanly, with why (e.g., exact guard/line numbers that block
   exploitation). This turns "unknown" into "verified safe".
7. **Do NOT post publicly:** never open issues/PRs, send mails, touch the tracker, or post on Matrix. Every finding goes
   through a separate adversarial verifier (Fable + Gemini cross-check) and end-to-end proof lane first.

## Required outputs in `/srv/qubes-lab/runs/completion-20261212/<lane>/` on AWS
- `SUMMARY.md`: ranked table of findings (severity, component, boundary crossed, default/opt-in, evidence tier, PoC result),
  plus summary of clean surfaces audited.
- `findings.json`: machine-readable list of findings (`id`, `title`, `component`, `version`, `attacker`, `victim`, `config`,
  `boundary`, `severity`, `evidence_tier`, `reproduced`, `poc_path`, `patch_path`, `upstream_repo`, `duplicate_check`).
- `covered-clean.md`: audited surfaces that held up cleanly (with file/line/guard citations).
- `finding-NN/`: `report.md`, `poc/` (runnable script + verbatim before/after output), `patch/` (if fixed).
