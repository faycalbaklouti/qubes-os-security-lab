# DECISION: Whonix/whonix-firewall#23 - rewrite

PR: https://github.com/Whonix/whonix-firewall/pull/23, open, head `2b646a40` (read from GITHUB-SNAPSHOT taken
2026-12-16T06:16:18Z): 0 comments, 0 reviews, no maintainer request. Base `master` 919cbd69 (tag 19.6-1), unchanged.
User report: viajred, https://forums.whonix.org/t/23583; arraybolt3 (post 4): with a working firewall loaded,
"applying atomically would be the better option"; (post 2): the lockdown has to be applied as much as possible.

Writer of this revision: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, this lane; Fable unavailable at lane start).

## Why not keep 2b646a40

1. The nine lockdown statements are written twice in `firewall_lockdown()`: in a heredoc for `nft --file -` and as
   the nine commands kept for the fallback. A later change to the lockdown has to be made in both places
   (qubes-code-quality C3.7; the maintainers' concern about duplication).
2. The commit carries `Co-authored-by: sisyphus-dev-ai` (C5.3, user 14 Dec).
3. Its code came from lane EXP-U15-ver, which has no session record on aws2, so it counts as unverified authorship.

## Earlier rework not reused

RESUBMIT-CODE-Whonix-whonix-firewall-w2 had reached the same design, but it left no transcript on aws2, so its code
is unverified. This lane wrote the change again in this session (`git log` author/committer faycalbaklouti, every
line typed here) and wrote its own comment and commit message. Its kit scripts (probes and captures, test harness
only, not submitted) were reused with the qube names changed and one quoting bug fixed (`cap-stop.sh`).

## Owner note (C1.2)

- Owner: `firewall_lockdown()` holds the nine statements; `on_failure()`, its only caller, decides how they are applied.
- Existing mechanism reused: every statement goes through `${nftables_cmd}` (`enable-firewall` line 40), the same
  hook firewall-common uses to collect its ruleset (`write_nft_script`) and load it with one `nft --file`.
- Siblings: `whonix_firewall` run directly keeps the old ruleset when the new one fails; only the service path calls
  `on_failure()`, which also runs at boot and when no Whonix marker is present.
- Places this patch changes: one line of `on_failure()` plus a three-line comment. `firewall_lockdown()` is unchanged.

## The change

`nftables_cmd="echo" firewall_lockdown | ${nftables_cmd} --file - || firewall_lockdown || true`

## Counts

- Lockdown statements: 1 place on base, 2 on the old head, 1 on this revision.
- `git diff --shortstat master`: old head `1 file changed, 20 insertions(+)`; this revision
  `1 file changed, 4 insertions(+), 1 deletion(-)`.

## Commits and tests

One commit, no trailer. No test commit: no file in `tests/` runs `enable-firewall`, CI runs only
`test_firewall_dry_run.sh`, and the property (one kernel transaction) needs a kernel; a stub `nft` would only assert
what it recorded (C4.5). Verification: shellcheck clean (as on master), the dry-run suite 95 passed / 0 failed on
master and on this commit, the generated rulesets byte-identical, `reloadfirewall_errexit` passing, function-level
arms with the real nft, the `.deb` build, and a live run on Qubes OS 4.3.2.

## Kind

`[bug:low]`, unchanged: only traffic from the gateway itself, during a failed restart; no security claim.

## Submission status

Non-security; this is a revision of an open PR that the lane task asks for (no pacing, user 16 Dec).
