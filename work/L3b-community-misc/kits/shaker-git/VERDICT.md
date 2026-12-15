# unman/shaker: sys-git ignores the qrexec argument (per-repo policy bypass)

Recommendation: SUBMIT (issue + PR; a PR alone with the same text is also fine). `[low priority]` tag: no.

## Facts
- Upstream `https://github.com/unman/shaker`, branch `main`, HEAD `963a992539822518245dfb40533f909e33cac51e` (2026-11-01). Same SHA as the audit. `git/` last touched by `5b027e4`.
- Maintained: yes (commits Jul and Nov 2026; issues answered).
- Design intent confirmed: commit `f67aea1` ("Sys-git - allow fine grained access controls in policy file", unman, 2022-11-16) added `+$3` to `git-qrexec` and README text: "These rules will allow QUBE to access the REPO repository on sys-git, but no other." The server side never used the argument.
- Duplicates: none in 35 issues/PRs.
- No CONTRIBUTING, DCO or AI policy.

## Attacker and setup
- Opt-in community Salt formula (`git.create` + `git.install_client`). Attacker: a compromised client qube that the user allows to use one repository via the README's per-repo rule (or approves in an `ask` prompt showing `qubes.Git+REPO`).
- Gain: read every repository in sys-git and push (including force-push) into any of them. Integrity and confidentiality break across qubes, within this tool.
- With the shipped catch-all `qubes.Git * @anyvm @anyvm ask` rule the user still sees the argument in the prompt, so they believe they approved only that repository.

## Verification (tier: container, real git + real service script; qrexec hop stand-in)
- `tests/shaker-git-test.sh`, Debian 12 container (`git 2.39.5`), service run with `QREXEC_SERVICE_ARGUMENT` as qrexec does. Logs `logs/pre.log` (2 FAIL: secret cloned, secret overwritten by push) and `logs/fix.log` (ALL PASS, legit clone/push unchanged).
- `logs/reproducer-oneliner.log`: the issue's one-line reproducer, pre prints `secret`'s ref advertisement, fix prints nothing.
- `sh -n` OK; shellcheck reports only the two pre-existing info notes.

## Patch
`patch/0001-git-serve-only-the-repository-named-in-the-qrexec-ca.patch` (+3 lines in `git/qubes.Git`).

## Other advisory-56 shaker findings
- GitHub CLI key: separate kit `kits/shaker-gh-key`.
- `nft` `dnat-dns` load failures (mullvad/pihole/dnscrypt): namespace model only, belongs to the community-VPN lane (L3a); not repeated here.
- `syncthing` `Restart=on-failur` typo, `print_client` `0.0.0.0` bind, `setup_mutt.sh` password in argv/mode 0644, `in.sh` dom0 glob: low impact, not sent (would be minor-PR noise). Recorded in tracker only.
