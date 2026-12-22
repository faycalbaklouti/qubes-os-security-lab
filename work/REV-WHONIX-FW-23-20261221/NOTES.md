# REV-WHONIX-FW-23-20261221 notes

skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-submission-council 2026-12-21T19:06:39Z
guide read: no references/repos/whonix-firewall.md exists in qubes-code-quality; read the repository itself instead (C0.0) 2026-12-21T19:06:39Z
Writer: Claude Opus 5.5 (anthropic/claude-opus-5-5; family.note: Fable unavailable at lane start). One short stretch of this session ran on ai-gateway-anthropic/claude-opus-5-5 (same model, other route) while the skills were read.

## Maintainer comment (C6.3)
adrelanos, 2026-12-21T17:59:37Z, https://github.com/Whonix/whonix-firewall/pull/23#issuecomment-7921632426:
"Looks clever. But it relies on firewall_lockdown not introducing echo / printf output. So instead, I think it's better to just ship a static nft script and load it."
One sentence: replace the echo-pipe trick with a shipped static nft file that the lockdown loads.
Asked for: a static nft script in the package; the lockdown loads it.
Not asked for: other ruleset changes, flush ruleset, touching ip6 nat, tests, changes to the per-flavour firewall scripts.

## Repository read (rule 7e)
- master 919cbd6973baddadbe5de26a5b292d3c031c22db (= PR base; PR head 237894b5740d is one commit on it).
- debian/whonix-firewall.install: `etc/*` and `usr/*` (genmkfile debinstfile): any new file under usr/ ships, no packaging edit.
- debian/rules: dh with dh_apparmor; no Makefile in repo.
- Static data dirs today: usr/share/whonix-ws-firewall/unit_tests/ (legacy name), usr/share/applications, usr/share/lintian. No usr/share/whonix-firewall yet.
- AppArmor: etc/apparmor.d/whonix-firewall, profile /usr/libexec/whonix-firewall/** (complain mode, TODO disable) lists `/usr/sbin/nft mrix` and `owner /var/lib/whonix-firewall/firewall.nft r/w`: nft inherits that profile, so the file it reads belongs in the profile.
- Callers: `grep -rn firewall_lockdown` -> only usr/libexec/whonix-firewall/enable-firewall (definition line 53, call in on_failure line 73). `nftables_cmd` in enable-firewall is set on line 40 and used only by firewall_lockdown. firewall-common has its own nftables_cmd default (write_nft_script) for the flavour scripts; enable-firewall does not source it.
- Generated rulesets use the same add/delete/add idiom in one file (test-output/new/gateway-default.nft lines 2-12), so the idiom inside one nft --file transaction is the project's own.
- Tests: tests/test_firewall_dry_run.sh (CI only, destructive, dry-run of the flavour scripts with nft --check) and tests/test_reloadfirewall_errexit.sh. Neither runs enable-firewall.

## Owner note (C1.2)
1. Owner: firewall_lockdown() in enable-firewall holds the lockdown ruleset; on_failure() is its only caller.
2. Existing helper: none in enable-firewall; firewall-common's nft_load is `nft --file "${firewall_script}"` (same call shape, other file); not sourced here.
3. Siblings: the flavour scripts write a whole ruleset to a file and load it with one `nft --file` (firewall-common nft_load).
4. Places this patch will change: enable-firewall firewall_lockdown() body, on_failure() back to master's line; new usr/share/whonix-firewall/lockdown.nft; one AppArmor read rule.
skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-submission-council 2026-12-22T15:08:05Z (resumed session, ai-gateway-anthropic/claude-opus-5-5)
