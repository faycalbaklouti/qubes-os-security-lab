# EXP-U53: split-browser: finish the live check of the bookmarks finding

| Field | Value |
|---|---|
| Rank | 23 |
| Category | `unspecified-high` |
| Hosts | aws3 private lab `u53`, or throwaway qubes on perf3bm |
| Effort | 3 to 4 hours |
| Depends on | nothing |
| Coverage table rows | 83 |

## Why it matters

EXP-U8 finding 05 (12 Dec) says that in `qubes-app-split-browser` 0.17.5 a compromised disposable browser can save bookmarks that the persistent side later loads with the system principal in clean disposables (`chrome://`, `javascript:`, `file://` addresses), and that the bookmark chooser shows escape and bidirectional characters unsanitised. The coverage page holds it: "Needs a live Firefox check of the null-principal change before any issue or PR."

A lane directory `EXP-U8-05-e2e` holds stock and patched builds (`repo/`, `repo-patched/`, `vm-stock.tar`, `vm-patched.tar`) and no summary. The check was started and never reported.

The attacker is a web page that takes over the disposable browser. The boundary is disposable to the persistent bookmark store to later disposables. The whole point of the tool is that nothing from a browsing session persists unless the user saves it. It is an opt-in package from the contrib repository.

## Already covered (read first, don't repeat)

- Ledger e3 (`e3-contrib-mirage-coverage.md`), `EXP-U8/SUMMARY.md` and `findings.json`, `EXP-U8-ver/verdicts.json`.
- `EXP-U8-05-e2e/`: start from its artifacts.
- The coverage page (`docs/uncovered-territories-coverage-2026-12-12.md`), table 3, row U8-05.

## Scope

`QubesOS-contrib/qubes-app-split-browser` `master` at `3bf9c08`: `vm/qubes-split-browser-disp/usr/share/split-browser-disp/firefox/sb.js` and `sb-load.js`, `vm/qubes-split-browser-disp/etc/qubes-rpc/split-browser-disp`, and on the persistent side `vm/qubes-split-browser/usr/bin/split-browser`, `split-browser-bookmark`, `split-browser-bookmark-pretty`, `split-browser-bookmark-pretty2url`, `split-browser-cmd` and `etc/split-browser/10-defaults.bash`. The Tor Browser and Firefox ESR versions in the current templates.

## Method

1. Set up a persistent qube and a disposable template with the stock package and Tor Browser or Firefox ESR.
2. Baseline: save a bookmark from a disposable and open it in a new disposable.
3. From a root shell in a disposable, standing in for a compromised browser, send bookmark lines through the same call the extension uses: addresses with privileged schemes, control characters, very long lines.
4. Open them from the chooser in a fresh disposable. Record which principal the load gets and whether a privileged page or a script runs.
5. Repeat with the patched package. Regression: normal bookmarks, and the login, print and download commands still work.

## Expected proof

Before and after logs, and whole-screen captures for the chooser case. The fix as a small pull request text for the judge queue; check the contrib repository's open issues and pull requests first.

## Standard lane rules

- Read `/srv/qubes-lab/runs/completion-20261212/EXP-RULES.md` and `/srv/qubes-lab/runs/completion-20261212/BRIEF.md` on `aws` (and `/home/user/AGENTS.md` on the workstation) before starting.
- Defensive audit under the Qubes OS threat model only. A security finding must name a realistic attacker, the affected setup (default or opt-in), and a demonstrated confidentiality, integrity, or isolation break. Frame reliability, functional, and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness/ASan/UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, KSM state (`KSM on at L0` for nested labs, `KSM off` on `perf2bm`/`perf3bm`), and exact package versions or commit SHAs in every log.
- Search `/srv/qubes-lab/tracker` (`advisories/`, `proofs/`, `docs/`) and upstream issues/PRs before writing up any finding. Link existing user reports (`existing-issue`); non-security bugs found only by code analysis stay `tracker-only` under the `qubes-devel` steer, while verified security findings are exempt.
- Never post, push, comment, send mail, edit `/srv/qubes-lab/tracker`, start subagents, or post on Matrix. Do not touch `amd2` or unrelated AWS instances.
- On shared hosts (`perf2bm`, `perf3bm`, `aws3`/`aws4` `lab1`), use throwaway qubes (`e2e-exp-u53-*`), take `flock /root/e2e/LOCK` and log to `/root/e2e/SWAP.log` for any dom0 package swap, and restore stock packages with `rpm -V` clean before releasing the lock. Destroy private nested labs and scratch clones when finished.
- Lane directory on `aws` (`ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws`): `/srv/qubes-lab/runs/completion-20261212/EXP-U53/`. Write `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}`, and a one-line `STATUS` (`done` or `blocked: <reason>`) last.
