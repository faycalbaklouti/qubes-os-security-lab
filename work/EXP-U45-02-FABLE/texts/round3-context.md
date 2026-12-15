# Context for the shape round (EXP-U45-02-FABLE, round 3)

Tree under review: 0713fb8ded7dcd3d1aaf5f534dbd89fe3546a187, commit a86acc0099e360be27ad15a7ef724949a0bf6d40 on base `origin/main` 71aa2456e23875fcb8353af684811cb7d800d214. Full checkout: /srv/lanes/EXP-U45-02-FABLE/work/repo (branch `fix/split-gpg-import-ask`); unmodified `main`: /srv/lanes/EXP-U45-02-FABLE/work/main-tree.

`git diff --numstat origin/main HEAD`: `1 1 playbooks/templates/split-gpg.policy.j2`, `7 0 tests/verify-split-gpg.yml`. Round 2 changed only the commit message and one test line (whole-line match with `.splitlines()`); responses in /srv/lanes/council/EXP-U45-02-FABLE/round-2/RESPONSES.md.

Lint on this tree and on `main` (CI's commands): `yamllint .` rc 0; `ansible-lint` 26.11.1 passes with the same 6 existing warnings on both trees; the shellcheck selection matches no file.

Live so far (Qubes OS 4.3.2, qubes-core-qrexec-dom0 4.3.15, qubes-gpg-split 2.0.87, qubes-ansible 1.4.3): before any collection policy, qrexec evaluates `qubes.GpgImportKey personal -> @default` as `AccessDenied (no matching rule found)`, no policy file in dom0 mentions the service, and dom0 logs `qubes.GpgImportKey: personal -> @default: denied: no matching rule found` for the documented `qubes-gpg-import-key` command. The runs with the packages built from `main` and from this tree, and `tests/test.yml` in three arms, are in progress.

Sourced facts are unchanged from /srv/lanes/EXP-U45-02-FABLE/work/texts/round2-context.md.
