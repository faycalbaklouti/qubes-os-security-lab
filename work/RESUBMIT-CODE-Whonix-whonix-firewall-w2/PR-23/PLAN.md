# PLAN: Whonix/whonix-firewall#23 (revision)

Problem. When `systemctl restart whonix-firewall` fails on a running gateway (for example a typo in
`50_user.conf`), `enable-firewall` calls `firewall_lockdown()`, which runs nine `nft` commands: the fourth deletes
the loaded ruleset and only the last three add the drop policies, so traffic from the gateway itself leaves
unfiltered for 0.1-0.5 s (measured 13 Dec on Qubes-Whonix 18). Reported by a user on the Whonix forum
(https://forums.whonix.org/t/23583).

Owner: `firewall_lockdown()` holds the nine lockdown statements; `on_failure()` (its only caller) decides how they
are applied. Existing mechanism: every statement goes through `${nftables_cmd}` (`enable-firewall:40`), the same
indirection the firewall scripts use to collect their ruleset (`firewall-common` `write_nft_script`) and load it
with one `nft --file` (`nft_load`).

## Options
A. Keep head 2b646a40: a heredoc with the nine statements fed to `nft --file -`, the nine commands kept as the
   fallback. +20/-0. Con: the same nine statements twice in one function; any later change to the lockdown has
   to be made twice (qubes-code-quality C3.7). Commit has a `Co-authored-by: sisyphus-dev-ai` trailer (dropped
   in every option).
B. Replace the nine commands with one transaction, no fallback. Smallest code. Con: drops partial application,
   which the developer asked to keep (forum #2: "refuse to partially apply the lockdown if anything goes wrong
   ... Non-atomic application is safer than atomic here and is done by design").
C. One bash array with the statements, fed to `nft --file -`, loop over it on failure. No duplication, but
   rewrites the developer's deliberately step-by-step function (about +22/-13).
D. Leave `firewall_lockdown()` byte-identical and let it produce the transaction: in `on_failure()`,
   `nftables_cmd=echo firewall_lockdown | ${nftables_cmd} --file - || firewall_lockdown || true`.
   With `echo` the function prints exactly its nine statements; `nft --file -` applies them as one transaction;
   if `nft` refuses it, the nine commands run one by one as today. About +4/-1, one place for the statements.
   Con: indirection; a reader must see that `nftables_cmd=echo` prints the commands (3-line comment).
   Checked with real nft 1.0.9 in a network namespace: 1 generation, old ruleset replaced in place; with a
   stand-in refusing `--file`: 7 generations, same three drop chains.

## Maintainers' preference (evidence)
- arraybolt3, forum #4: on a restart with a working firewall loaded "applying atomically would be the better
  option"; #2: the lockdown must still apply as much as possible if something fails. Rules out B; A, C, D keep both.
- The repository builds rulesets by sending statements through `${nftables_cmd}` and loading them with one
  `nft --file`; D reuses exactly that, C and A add a second representation of the statements.
- Aaron Rainbolt's own polish commits remove redundant code and comments (d3ad0ce), which argues against A.
- The open question in #4 (keep the old ruleset on a failed restart instead of locking down) is the developers'
  call; the code doesn't guess it.

## Tests
No fixture in `tests/` runs `enable-firewall`, and CI runs only `test_firewall_dry_run.sh`; a stub-nft test would
assert what the stub recorded. Verification instead: shellcheck; function-level check in a network namespace in
three arms (base 7 transactions, fix 1, fix reverted 7) plus the fallback with a stand-in; the built `.deb`
on a throwaway Qubes-Whonix 18 gateway: failed restart with probes and captures, before, after, reverted;
regression: restart after fixing the typo, Tor fetch, boot with the typo in place.

## Choice
D. (Council round 1 may change this; see round-1/RESPONSES.md.)
