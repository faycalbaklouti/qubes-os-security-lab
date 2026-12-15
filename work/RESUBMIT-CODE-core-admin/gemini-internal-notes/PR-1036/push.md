# Push & PR update instructions for QubesOS/qubes-core-admin#1036

## Decision & tree identity

- Decision: **keep code** (`kind: pr-keep`), drop `Co-authored-by: sisyphus-dev-ai` trailer per 14 Dec rule (C5.3).
- Exact reviewed tree (`HEAD^{tree}`): `39ec465fc88a3ba39425fbffecf94f978697195c`.
- Live PR head `d3b9831115ef7250acb06b605d02b08b7bd5ad29` has the **exact same tree** `39ec465fc88a3ba39425fbffecf94f978697195c` (`git diff d3b98311 a65a97bc` is empty).
- Unsigned replacement commit in bundle: `a65a97bc186a4c1c73e7a699f2a1094789bd19c5` (parent `e4f81ba169bc5cd467c26ab9cf7f2970497a07af`, author & committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no `Co-authored-by` trailer).
- Council shape review: `/srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-CODE-core-admin-1036/round-1` (`RESULT: clean`, 3 valid critiques across 3 families — OpenAI GPT-6.3-astra, Google Gemini 4 Neon, Anthropic Claude Opus 5.5 — all `VERDICT: ship`).
- Human reviews/comments as of 2026-12-14T13:52:00Z: none (codecov bot only). `not_before`: now.

## Judge steps

1. Re-read live PR `QubesOS/qubes-core-admin#1036` (confirm still open, head still `d3b9831115ef7250acb06b605d02b08b7bd5ad29`, no new human review/comment within 24 h).
2. Unbundle `qubes-core-admin-1036.bundle` (`refs/heads/rcca/1036`), verify:
   - `git rev-parse HEAD^{tree}` equals `39ec465fc88a3ba39425fbffecf94f978697195c`
   - `git log -1 --format='%an <%ae>'` is `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`
   - commit message has no `Co-authored-by` trailer.
3. OpenPGP-sign commit `a65a97bc` with `C639016166787AC6` (`git commit --amend --no-edit -S` with author preserved), verify `git rev-parse HEAD^{tree}` still equals `39ec465fc88a3ba39425fbffecf94f978697195c`, and push with `--force-with-lease` to `faycalbaklouti/qubes-core-admin` branch `fix/firewall-expire-on-resume`:
   `git push --force-with-lease=refs/heads/fix/firewall-expire-on-resume:d3b9831115ef7250acb06b605d02b08b7bd5ad29 <fork-remote> HEAD:refs/heads/fix/firewall-expire-on-resume`
4. Run the Opus 5.5 prose step (with council prose round + D6 + `shape_check.py`) from `PR-1036/FACTS.md` and update the PR body in place (superseding `JUDGE-QUEUE/items/TIGHTEN-POSTS-20261214-r24-QubesOS-qubes-core-admin-1036.json`).
5. Log the action with `log_action.sh`.
