# EXP-U15-02 verdict: confirmed (low, not reachable by default), tracker-only

Claim: `pam_only_if_su` matches only PAM service `su`, so `su -` / `su -l` (service `su-l`) skip
`pam_wheel.so group=sudo`. Rated LOW by the audit lane.

Checked
- Same helper in shipped 53.0-1, stable 54.2-1 and master 3e4f1dae.
- Live on a real Whonix 18 qube (official 3:54.2-1): by default `user` cannot execute `su` at all (mode 0744 from
  permission-hardener). After the documented opt-in (`exactwhitelist`), `su u15target` is denied by pam_wheel but
  `su -l` and `su -` succeed with the target's password. With the one-line fix all three are denied; a member of
  group sudo keeps both forms.
- Attacker needs: su made executable again by the administrator, and the target account's password. Same qube.
  No boundary of the Qubes or Whonix threat model.
- No user report on GitHub (Kicksecure/security-misc issues and PRs) or the Whonix and Kicksecure forums.

Decision: bug:low (hardening). Path: tracker-only (rule 7g). Patch kept: `finding-02/patch/` (1 line).
Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a6c4481a6eecb0d47c7ba3f26934b24cef7d2a56/proofs/Kicksecure__security-misc__pam-su-login-shell/README.md
