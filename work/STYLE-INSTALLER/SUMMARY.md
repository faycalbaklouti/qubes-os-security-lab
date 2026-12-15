# STYLE-INSTALLER Summary

## Coverage

All 7 installer repositories are complete with source code inspection, CI/packaging inspection (`QubesOS/qubes-continuous-integration` templates and `qubes-builderv2` R4.3/R4.2 component configs), full git history analysis, and complete GitHub PR/review datasets (`STYLE-DATA-20261214/prs/<repo>.jsonl`, 7/7 `.done`). No data is missing.

| Repository | Default branch & HEAD read | All-time / since-2024-12-14 kept commits | PRs total / merged kept / closed kept / excl | Merged vw med / p75 | Guide |
|---|---|---:|---:|---:|---|
| `qubes-anaconda` | `main` `388f85b2` | 113 / 15 (2 AI-disclosed excl) | 43 / 35 / 5 / 3 | 13.0 / 45.5 | `repos/qubes-anaconda.md` (75 lines) |
| `qubes-anaconda-addon` | `main` `d19b7de1` | 97 / 8 | 30 / 26 / 0 / 3 | 11.5 / 31.5 | `repos/qubes-anaconda-addon.md` (78 lines) |
| `qubes-blivet` | `main` `cdfdcd09` | 32 / 0 | 18 / 17 / 1 / 0 | 3.0 / 11.0 | `repos/qubes-blivet.md` (68 lines) |
| `qubes-initial-setup` | `main` `39eb86d0` | 21 / 0 (1 `hippalectryon-0` excl) | 6 / 5 / 0 / 1 | 24.0 / 30.0 | `repos/qubes-initial-setup.md` (65 lines) |
| `qubes-lorax` | `main` `9960cef2` | 23 / 0 | 13 / 11 / 2 / 0 | 0.0 / 4.5 | `repos/qubes-lorax.md` (64 lines) |
| `qubes-lorax-templates` | `main` `e0200b27` | 65 / 0 | 23 / 18 / 4 / 1 | 1.5 / 13.5 | `repos/qubes-lorax-templates.md` (74 lines) |
| `qubes-pykickstart` | `main` `ae7889ae` | 22 / 3 | 11 / 10 / 1 / 0 | 4.5 / 11.2 | `repos/qubes-pykickstart.md` (65 lines) |
| **Family pooled** | 7 repos | 373 / 26 | **144 / 122 / 13 / 8** | **6.0 / 26.8** | `FAMILY.md` |

## Key findings and skill corrections

1. `qubes-code-quality/references/repos.md` omits 6 of the 7 installer repos and lists line length `80` for `qubes-anaconda-addon`, which is actually formatted with `black` default **88** columns (`2fca23398cfc`, 68 lines in 81-88 chars).
2. `qubes-code-quality/SKILL.md` C2.5's `No extra parentheses [#30]` misreads `qubes-anaconda-addon#30`: the comment was from a non-maintainer (`ryrona2`) about Black 88-column wrapping and was withdrawn (`"Okay."`). Also, 0 of the 7 repos import `qubes.exc` or use the `untrusted_` prefix.
3. `qubes-lorax` is R4.2-only (`host-fc37`, dropped from `qubes-builderv2` `qubes-os-r4.3.yml`, no `release4.3` branch); R4.3 fixes should not be sent there.
4. None of the 7 repos runs linters or unit tests in CI (all 7 include only `gitlab-base.yml` + `gitlab-host.yml`), and PR openQA does not test installer flows (`qubes-anaconda-addon#23`). All 7 reserve `version`/`rel`/`%changelog` bumps strictly to maintainers.
5. Pooled merged human PR bodies across the 7 repos have median **6.0** visible words (p75 26.8; external humans n=21: median 27, p75 73.0), with **0/122** `<details>` folds, because technical rationale lives in commit or `.patch` headers. `qubes-description-quality` D2.2's 150-word target is too loose for this family (proposed target: 40-100 visible words, keeping full traces folded per standing rule).

## Deliverables

- `repos/qubes-anaconda.md`
- `repos/qubes-anaconda-addon.md`
- `repos/qubes-blivet.md`
- `repos/qubes-initial-setup.md`
- `repos/qubes-lorax.md`
- `repos/qubes-lorax-templates.md`
- `repos/qubes-pykickstart.md`
- `FAMILY.md`
- `data/commits_summary.csv`, `data/commits_summary.json`
- `data/prs_summary.csv`, `data/prs_summary.json`
- `data/packaging_matrix.csv`, `data/code_metrics.json`, `data/family_summary.json`
- `SUMMARY.md`
- `STATUS`
