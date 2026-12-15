# Held: L1b-i5-firewall-stop-11352 (judge lane JQ6-L1b, 12 Dec 2026)

Verdict: **held, no PR now**.

Live state of https://github.com/QubesOS/qubes-issues/issues/11352 (checked 12 Dec 2026, after 15:27 UTC):
open, labels `P: default`, `needs diagnosis`, `C: networking`, `affects-4.3`. Only two comments, both ours:
- 7572883790 (2026-12-10T02:30Z): diagnosis.
- 7654293522 (2026-12-12T15:26:55Z, lane JQ5-B2B): bare-metal test of the fail-closed variant and an offer to open
  a PR with the trimmed patch if maintainers want that direction.

No maintainer has replied. We asked minutes ago whether they want a PR, and the design question is open (the
reporter expects the opposite behaviour; docs and unman on qubes-doc#1657 say fail closed). Opening the PR now
would pre-empt our own question and go against ben's "Less PRs, but more quality".

Kit stays ready: `L1b-firewall-gui-builder/kits/i-5/` (commit `7a66877`, unsigned; sign with C639016166787AC6).
Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1bca1699f44e89f52caecb24a08283c9d90481fc/proofs/QubesOS__qubes-issues__11352/README.md

Unblock: a maintainer on #11352 says yes to a PR (or picks the fail-closed direction). Then re-read the thread,
rebase on current main, and open it `Fixes QubesOS/qubes-issues#11352`, `[bug:mid]` unless the maintainer frames
it otherwise. If a maintainer says deletion is intended, drop the kit (a doc fix instead).
