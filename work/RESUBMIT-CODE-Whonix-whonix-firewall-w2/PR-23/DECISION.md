# DECISION: Whonix/whonix-firewall#23 - rewrite

PR: https://github.com/Whonix/whonix-firewall/pull/23 (open, 0 comments, 0 reviews; head 2b646a40). Reported by a user on
the Whonix forum (https://forums.whonix.org/t/23583); arraybolt3 agreed there (post 4) that for a restart with a working
firewall loaded "applying atomically would be the better option".
Base: master 919cbd69 (tag 19.6-1). Revision: one commit on master, replacing 2b646a40.
Writer: Claude Opus 5.5 (this lane; Fable 5.2 unavailable per the writer gate on 15 Dec, which the 15 Dec rule allows).

## Why not keep 2b646a40
1. The same nine lockdown statements are written twice in `firewall_lockdown()`: once in a heredoc fed to
   `nft --file -`, once as the nine commands kept for the fallback. Any later change to the lockdown has to be made in
   both places, and a reader has to check that they still match (qubes-code-quality C3.7; the maintainers' "the amount
   of duplication").
2. The commit carries `Co-authored-by: sisyphus-dev-ai` (C5.3; the user, 14 Dec: no tool co-author trailer).

## Owner note (C1.2)
- Owner: `firewall_lockdown()` holds the nine statements; `on_failure()`, its only caller, decides how they are applied.
- Existing mechanism: every statement goes through `${nftables_cmd}` (`enable-firewall:40`), the indirection the
  firewall scripts use to collect their ruleset (`write_nft_script` in firewall-common) and load it with one
  `nft --file` (`nft_load`).
- Siblings: `whonix_firewall` run directly (the menu entry) keeps the old ruleset when the new one fails; only the
  service path calls `on_failure()`.
- Places this patch changes: one line of `on_failure()` (plus a three-line comment). `firewall_lockdown()` is
  byte-identical.

## The revision
`nftables_cmd="echo" firewall_lockdown | ${nftables_cmd} --file - || firewall_lockdown || true`: with `echo`,
`firewall_lockdown()` prints exactly its nine statements (the prefix assignment applies to that call only), and
`nft --file -` applies them as one transaction. If nft refuses it, the nine commands run one by one as before, so
the lockdown still applies as much as it can (arraybolt3, post 2). Same behaviour as the old head, one copy of the
statements.

## Counts (C3.7, C3.1, C6.4)
- Lockdown statements: 1 place on base, 2 on the old head, 1 on the revision.
- `git diff --shortstat` against master: old head `1 file changed, 20 insertions(+)`; revision
  `1 file changed, 4 insertions(+), 1 deletion(-)`. Changed non-test lines: 20 -> 5.

## Tests
No fixture in `tests/` runs `enable-firewall`, and CI runs only `test_firewall_dry_run.sh`; a stub `nft` would only
record what the code sent. Verification instead: shellcheck clean (after quoting the literal `"echo"`, SC2209);
`enable-firewall` run in a network namespace in a Debian 13 container with nftables 1.1.3, a Whonix gateway ruleset
loaded first: base 7 nft transactions, revision 1, revision reverted 7, revision with an nft stand-in that refuses
`--file` 7 with the same three drop chains, boot case (nothing loaded) 1 transaction; plus the live gateway run.

## Behaviour beyond the bug
None intended: the boot path applies the same statements, now in one transaction when nft accepts it (the boot arm
above). The open question from the forum (keep the old ruleset on a failed restart instead of locking down) is the
developers' call and stays out of the code.

## Submission status
Non-security (`[bug:low]`: only traffic from the gateway itself, during a failed `systemctl restart whonix-firewall`).
New non-security submissions are stopped since 14 Dec; this is a revision of an open PR that the lane task asks for,
so the judge decides whether to push it.
