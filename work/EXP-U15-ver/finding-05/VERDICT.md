# EXP-U15-05 verdict: confirmed (functional regression on master only), tracker-only

Claim: on security-misc master, `remount-secure 1` fails, `--check` defaults to level 1 instead of 3, and
`remountsecure=N` on the kernel command line crashes with an unbound variable. Rated LOW, no attacker.

Checked
- The code exists only from tag 54.3-1 (developers repository). Stable 54.2-1 and the 53.0-1 in the R4.3.2
  templates do not have it. `remount-secure.service` is disabled by preset; upstream's README calls the feature
  "In development".
- Live on a real Whonix 18 qube with a package built from master: all three reproduce, including a real boot with
  `remountsecure=2` (script and service fail with `BASH_REMATCH[3]: unbound variable`). With the patch all three
  work; levels 2 and 3 and the usage error are unchanged.
- No user report. Kicksecure/security-misc#203 is a general "test remount-secure" item, not this.

Decision: bug:low, not security. Path: tracker-only (rule 7g). Patch kept: `finding-05/patch/`.
Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2abd79c3cbe3a68c3b0146febdf3dcc970116cf3/proofs/Kicksecure__security-misc__remount-secure-level-parsing/README.md
