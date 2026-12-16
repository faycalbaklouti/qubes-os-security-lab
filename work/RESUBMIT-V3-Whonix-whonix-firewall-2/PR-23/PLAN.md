# PLAN: Whonix/whonix-firewall#23 (rework, code and text)

Author of this plan and of the code: Claude Opus 5.5 (Fable unavailable at lane start, 15 Dec rule).

## Problem

When `systemctl restart whonix-firewall` fails on a running Whonix-Gateway (for example after a typo in a file under
`/usr/local/etc/whonix_firewall.d/`), `enable-firewall` calls `on_failure()`, which calls `firewall_lockdown()`. Its
nine `nft` commands are nine transactions: the delete commands remove the loaded tables and only the last three add
the chains with policy drop, so for 0.1-0.5 s traffic from the gateway itself leaves unfiltered. A user reported it on
the Whonix forum (https://forums.whonix.org/t/23583); arraybolt3 (post 4) said that with a working firewall loaded
"applying atomically would be the better option", and (post 2) that the lockdown must still apply as much as it can
when something goes wrong.

## Owner

`firewall_lockdown()` holds the nine lockdown statements; `on_failure()`, its only caller, decides how they are
applied. Every statement goes through `${nftables_cmd}` (`enable-firewall` line 40), the same hook firewall-common uses
to collect its ruleset (`write_nft_script`) and load it with one `nft --file`.

## Options

A. Keep the open head 2b646a40: a heredoc with the same nine statements for `nft --file -`, the nine commands kept as
   the fallback. +20/-0. The statements then exist twice in one function, so a later change has to be made twice
   (qubes-code-quality C3.7). Its commit also carries a `Co-authored-by: sisyphus-dev-ai` trailer (C5.3).
B. Replace the nine commands by one transaction, no fallback. Smallest, but drops partial application, which
   arraybolt3 asked to keep (post 2).
C. Put the statements in a bash array, feed it to `nft --file -`, loop over it on failure. One copy, but rewrites the
   developer's step-by-step function (about +20/-13).
D. Leave `firewall_lockdown()` unchanged and let it produce the transaction, in `on_failure()`:
   `nftables_cmd="echo" firewall_lockdown | ${nftables_cmd} --file - || firewall_lockdown || true`
   With `echo`, the function prints its nine statements, one per line; `nft --file -` applies them as one transaction;
   if nft refuses it, the commands run one by one as today. +4/-1 (three comment lines, one changed line). With `pipefail`,
   the fallback runs if either side of the pipe fails (`echo` doesn't in practice); the left side runs in a subshell, so the temporary
   `nftables_cmd` never leaks into the fallback call.

## Maintainers' preference (evidence)

- arraybolt3, forum 23583 post 4 (atomic is better for a loaded firewall) and post 2 (still apply as much as possible):
  rules out B; A, C and D keep both.
- The repository already builds rulesets by sending statements through `${nftables_cmd}` and loading them with one
  `nft --file` (firewall-common); D reuses exactly that hook, A and C add a second form of the statements.
- Engineering judgement, not a cited preference: one copy of the statements (qubes-code-quality C3.7) and the
  smallest diff that keeps both of arraybolt3's requirements.
- The forum's open question (keep the old ruleset on a failed restart instead of locking down) is the developers'
  call; the code doesn't guess it, and the body mentions it once.

## Commits and tests

One commit on master 919cbd69 (tag 19.6-1), no trailer, author faycalbaklouti. No test commit: no file in `tests/`
runs `enable-firewall`, CI runs only `test_firewall_dry_run.sh` (it generates rulesets with `--dry-run` and needs no
kernel nftables), and the property here (one kernel transaction) can't be seen without a kernel; a test with a stub
`nft` would only check what the stub recorded (C4.5). Verification instead: shellcheck (same output as master apart
from the new line), the dry-run suite unchanged, a function-level run of `enable-firewall` with the real `nft` in a
network namespace (master, change, change reverted, an `nft` stand-in refusing `--file`, nothing loaded first), the
`.deb` built with `dpkg-buildpackage`, and a live run on a throwaway Qubes-Whonix 18 gateway (failed restarts with
probes and captures: stock, change, stock again; regression: restart after fixing the typo, Tor fetch from gateway and
workstation, boot with the typo in place).

## Text

New body from FACTS.md by prose_writer.py; title `enable-firewall: apply the lockdown in one transaction [bug:low]`
(commit subject 54 characters; the old 68 is over this repository's usual length). Visible: symptom, cause, change,
why one copy of the statements. Testing fold: three to five sentences and the decisive lines, full logs on the proof
page. Last line `Written with AI assistance: ...` from the lane records.

## Choice

D, confirmed after round 1 (round-1/RESPONSES.md): the lockdown takes 19-33 ms instead of 52-64 ms on both the boot
and the restart path (arms/timing.log), the fallback keeps partial application, and the body states visibly that the
gap can still occur on the fallback path. Comment reworded to say how echo builds the transaction.
