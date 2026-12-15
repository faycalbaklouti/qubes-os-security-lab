# EXP-U13-ver Independent Skeptical Review & End-to-End Verification Summary

Audited all 5 findings from lane `EXP-U13` against live upstream default branches, open PRs/issues, real Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`), rootless `podman 4.9.3`, and `registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest` (Python 3.15.2).

## Per-Finding Verdicts

| ID | Target | Verdict | Tag | Upstream Action | Proof Permalink | Queue Manifest |
|---|---|---|---|---|---|---|
| `EXP-U13-01` | `QubesOS/qubes-builderv2` (`12fc331b`) | **CONFIRMED & REFINED** (live Qubes 4.3.2 + podman E2E; dropped `QubesComponent` hash-format churn & redundant `QubesExecutor` symlink walk) | `[sec:mid]` | Ready PR (zero conflict with `#272`/`#273`) | [`4ee9b749.../README.md`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4ee9b74938a5602bba66d4808c3a0c68d728605b/proofs/QubesOS__qubes-builderv2__copy-out-isolation/README.md) | `EXP-U13-ver-builderv2-copy-out-isolation-pr.json` |
| `EXP-U13-02` | `QubesOS/qubes-app-linux-img-converter` (`1.2.19` / `a2a93245`) | **CONFIRMED & MINIMIZED** (live Qubes 4.3.2 E2E; trimmed 160-line rewrite down to 5-line `mv -fT --` + `--` fix) | `[sec:low]` | Ready PR | [`c7ffea27.../README.md`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c7ffea2780269c8c2610f77c2153eda5911882da/proofs/QubesOS__qubes-app-linux-img-converter__mv-no-target-dir/README.md) | `EXP-U13-ver-img-converter-mv-T-pr.json` |
| `EXP-U13-03` | `rustybird/qubes-split-dm-crypt` (`cd18d423`) | **PARTIALLY REFUTED / DOWNGRADED** (multi-VM `--ro` attach & paren-desc spoofing refuted on live Qubes 4.3.2; aborted-unlock DispVM leak & `double_detach` DispVM/unmapped checks confirmed; dropped 100-line Python-in-bash rewrite) | `[bug:low]` | Issue-only | [`3bd48df6.../README.md`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3bd48df67085cce92cd8df3aef7db705be2f1247/proofs/rustybird__qubes-split-dm-crypt__cleanup-and-detach/README.md) | `EXP-U13-ver-split-dm-crypt-issue.json` |
| `EXP-U13-04` | `QubesOS/qubes-builderv2` (`12fc331b`) | **CONFIRMED** (all 4 publish bugs verified in `qubesos-ci:latest`, 134 pytest passed; paced with `not_before: 2026-12-14T00:00:00Z` behind `#272`, `#273`, and `EXP-U13-01`) | `[bug:low]` | Paced PR (`not_before`) | [`0c0c5342.../README.md`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0c0c53423392d58be68eb93eab5edb488f0889fd/proofs/QubesOS__qubes-builderv2__publish-state-fixes/README.md) | `EXP-U13-ver-builderv2-publish-fixes-pr.json` |
| `EXP-U13-05` | `QubesOS/qubes-builderv2` (`12fc331b`) | **PARTIALLY REFUTED -> TRACKER-ONLY** (`gentoo.yml` & `kali.yml` already set component-level `maintainers`; `EXP-U13`'s `edit-iso-dispvm.sh` XML-escaping patch actually corrupts `<![CDATA[@PASSWORD@]]>` in `autounattend.xml`; remaining `sed` `/\&` bug (~40.5%) & `min-distinct-maintainers: 0` operator misconfig are too minor to crowd `qubes-builderv2`) | `[bug:low]` (tracker-only) | Held / tracker-only | N/A | None |

## Cleanup

- Removed all throwaway qubes (`e2e-u13v-*`), disposable VMs, `/etc/qubes/policy.d/29-e2e-u13v.policy`, and `/root/e2e/exp-u13-ver` from both `aws3-lab-dom0` and `aws4-lab-dom0`.
- Verified `0` leftover `u13v` qubes on both Qubes hosts.
