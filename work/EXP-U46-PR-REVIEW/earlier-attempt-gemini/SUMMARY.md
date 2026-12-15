# EXP-U46-PR-REVIEW summary

Technical verdict: **`VERDICT: confirmed [sec:low] ready`** (with small pre-submit patch, proof-scrub, and PR-body precision fixes).

Governance status: **`blocked`** on model-family independence. This lane was assigned `openai/gpt-6.3-astra` to provide an independent second model family after `EXP-U46` ran on Gemini and `EXP-U46-ver` fell back from `anthropic/claude-fable-5-2` to Gemini. `openai/gpt-6.3-astra` declined this turn under a usage-policy / safety stop, so this review also ran on `ai-gateway/gemini/gemini-4-neon` (thinking xhigh). An independent non-Gemini reviewer (e.g., `anthropic/claude-opus-5-5` alongside the required Opus 5.5 prose pass) is still needed before posting.

## Key findings

| Check | Result |
|---|---|
| Duplicates | Clean: 0 matches across all 68 PRs/issues in `QubesOS/openqa-tests-qubesos`, `QubesOS/qubes-issues`, `submissions.md`, tracker, and `JUDGE-QUEUE` (only `EXP-U46`'s withdrawn item in `held/`). |
| Security grounds | Confirmed `sec:low`. Independently verified `fepitre-bot` automatic `pr-*` mirroring (including `author_association: NONE`), `ci_config_path: null`, `.gitlab-ci.yml` mirroring, `scripts/combine-and-sign-repo`, and `atestrepo.py`'s Arch `qubes-test.db` symlink fetch. |
| Patch `f6e79b1d` vs `main` (`75ca7bdb`) | Core symlink/traversal/staging design is sound and preserves Arch `repo-add` symlinks. Adversarial 27-case testing found 4 small fixes before submit: cap `S_IFLNK` read at 4096 bytes, catch `RuntimeError`/`NotImplementedError`/`OSError` so malformed ZIPs return 400 not 500, drop `os.chmod(extracted_repo, 0o755)` (widens mode under `umask 0027`), and tighten dangling/trailing-slash symlink checks + trim commit body from 11 to <=10 lines. |
| Ready vs draft | Container proof (real Leap 15.6 `openQA` + stock `apache2` + `openqa-cli` as `geekotest:www`, three arms, real `qubes-core-admin` & `qubes-core-qrexec` artifacts) is sufficient for a **ready** PR. |
| Proof / PR text | Scrub internal audit IDs (`EXP-U46`, `u46-patch-bypass`, `exp-u46-b7290b44`) and `boot_id` from `proof-for-publish/` files; tighten `pr-body.md` wording on Apache 403 vs `openqa-webui:9526` and `~geekotest/.config/openqa/client.conf` (`0640` vs `/etc/openqa/client.conf`). |

## Deliverables

- `/srv/qubes-lab/runs/completion-20261212/EXP-U46-PR-REVIEW/VERDICT.md`
- `/srv/qubes-lab/runs/completion-20261212/EXP-U46-PR-REVIEW/SUMMARY.md`
- `/srv/qubes-lab/runs/completion-20261212/EXP-U46-PR-REVIEW/STATUS`
