# PLAN: Whonix/whonix-firewall#23 revision after adrelanos's review

Problem: when a firewall (re)start fails, firewall_lockdown() runs nine separate nft commands and deletes the loaded
tables before the drop chains exist, so the gateway's own packets leave unfiltered for a moment. The PR head fixes
that by piping `nftables_cmd=echo firewall_lockdown` into `nft --file -`; adrelanos (21 Dec) prefers a static nft
script that is shipped and loaded, because the pipe breaks as soon as the function prints anything else.

## Options
A. Static file /usr/share/whonix-firewall/lockdown.nft with the nine statements of today's firewall_lockdown(), and
   firewall_lockdown() becomes `${nftables_cmd} --file /usr/share/whonix-firewall/lockdown.nft`. on_failure() goes
   back to master's `firewall_lockdown || true`. Plus one AppArmor read rule.
   No fallback, as an explicit decision put to the maintainer in the PR text: if nft cannot read the file, the
   lockdown installs no rules (the old ruleset stays; at boot nothing is loaded), the unit still fails and
   failed.status is still written. The file ships in the same package as enable-firewall, so it is missing only on
   a damaged install. A fallback would be a second copy of the ruleset, which adrelanos's comment asks to avoid.
B. As A, but keep the nine single commands as a fallback when `nft --file` fails. Two copies of the ruleset, which
   is what the earlier review of this PR removed; adrelanos asked for the static script instead of shell output.
C. Ship the file executable under /usr/libexec/whonix-firewall/ with a `#!/usr/sbin/nft -f` shebang and run it.
   Lands inside the AppArmor glob /usr/libexec/whonix-firewall/** as its own profile, mixes data into libexec, and
   runs nft by path from the shebang instead of the `${nftables_cmd}` hook.
D. Drop firewall_lockdown() and call nft in on_failure() directly. Saves two lines but renames nothing useful and
   moves the ruleset knowledge into the error handler.

## Content of lockdown.nft (same behaviour as master)
add table inet nat / add table inet filter / delete table inet nat / delete table inet filter / add table inet nat /
add table inet filter / three `add chain inet filter {input,forward,output} { type filter hook ... priority 0; policy drop; }`.
Not `flush ruleset`: that would also remove tables the lockdown never touched (Qubes' own ip/ip6 qubes tables,
Whonix's ip6 nat), a behaviour change nobody asked for. The add-before-delete lines keep the delete from failing
when nothing is loaded (boot), the same idiom the generated rulesets use (test-output/new/*.nft). Header: the
repository's two-line copyright comment; no shebang, since the file is loaded with --file and is not executable.

## Packaging
debian/whonix-firewall.install installs usr/* wholesale, so the file ships at /usr/share/whonix-firewall/lockdown.nft
with no packaging edit; check with dpkg-buildpackage + dpkg -c and lintian in Debian 13.

## Must keep working (C1.5)
normal start of gateway/workstation/host firewall (enable-firewall success path unchanged); lockdown at boot with
nothing loaded; lockdown over a loaded ruleset; Qubes' own nft tables untouched; ip6 nat untouched (as master);
dry-run suite rulesets byte-identical; AppArmor profile parses.

## Tests
A separate commit after the fix adds one test to tests/test_firewall_dry_run.sh that reuses nft_syntax_check (the
suite's timeout wrapper and nft --check) on the shipped lockdown.nft (catches a broken file; atomicity stays in the
proof).

## Verification (after council round 1)
1. Namespace on the lab host (nft 1.0.9, kernel 6.8, KSM off): a ruleset whose output chain drops 192.0.2.0/24 plus a
   foreign table; a sender floods UDP to 192.0.2.1 through a veth, the peer namespace counts arrivals; run
   enable-firewall without a marker file (lockdown path) on master, this revision and this revision reverted; count
   `# new generation` lines of nft monitor; diff final rulesets; foreign table kept; a separate arm with nothing loaded;
   arms with lockdown.nft missing, once with nothing loaded and once with a ruleset loaded (ruleset left,
   diagnostic, failed.status); one arm with extra echo/printf output added inside firewall_lockdown().
2. Debian 13 container (nftables 1.1.3, as Whonix 18): dpkg-buildpackage, dpkg -c, lintian, install the .deb, run the
   lockdown, apparmor_parser -Q on the profile, both repository test suites on master and on the branch.
3. Throwaway Qubes-Whonix gateway on a bare-metal Qubes OS 4.3.2 host, stock package vs built package: failed restart,
   transactions, gateway probe packets on a throwaway uplink qube's vif, Qubes tables kept, normal start after the typo
   is removed, AppArmor log for lockdown.nft; workstation normal start and failed restart if the pool has room.

## Choice
Option A (maintainer's stated preference; one copy of the ruleset; the repo's /usr/share data layout; the
`${nftables_cmd}` hook stays as adrelanos wrote it).
