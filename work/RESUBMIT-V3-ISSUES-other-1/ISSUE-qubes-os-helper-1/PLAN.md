# PLAN: Gizooyx/qubes-os-helper#1 body rework (author: Claude Opus 5.5)

Problem: the live body lists four mechanisms with harness numbers, claims execution "even under test=True" (true only for a highstate, not the helper's own dry run), and has no security-grounds lead.

Options:
A. Edit the old body in place: fix the test=True claim, add grounds. It stays a mechanism list.
B. Short issue: grounds first (compromised qube to dom0 home folder and /srv/salt as root), what the user doesn't see, steps, expected/actual, one fold with the three decisive live lines from the 16 Dec bare-metal run, a pointer to PR #2 for the fix and proof. Title states the symptom.

Maintainers' preference: the repository has no other issues. ben (12 Dec): when a PR exists, the PR carries the explanation. Choice: B.
