# Responses, REV-WHONIX-FW-23-PLAN round 1 (author Claude Opus 5.5)

## Blocking
1. Packet test starting from an allow ruleset. Accepted. The packet arm now starts from a ruleset whose output chain
   drops the probe traffic (192.0.2.0/24), so the receiver sees nothing before the lockdown and any probe it sees during
   the lockdown comes from the gap. Arms: master, this revision, this revision reverted (= master tree again), each from
   the drop ruleset; plus a separate arm with nothing loaded (boot). PLAN.md "Verification" updated.
2. No-fallback argument. Accepted in part. Not every batch failure also breaks the single commands: a missing or
   unreadable lockdown.nft does not. That file ships in the same package as enable-firewall (debian/*.install installs
   usr/* wholesale), so it is missing only on a damaged install, the same condition that removes enable-firewall itself.
   No fallback copy of the nine commands (that duplication was the earlier review's point, and adrelanos asked for the
   static script instead). Added to the verification: run the lockdown with the file removed from the installed package
   and record the ruleset left behind, the nft diagnostic in the journal, failed.status and the unit result. The
   dependency is named in the PR text's testing fold.
3. Real target. Accepted. Added a before/after run on a throwaway Qubes-Whonix gateway (whonix-gateway-18 AppVM from
   the signed community template RPM) on a bare-metal Qubes OS 4.3.2 host, with the stock package and the built
   package of this revision: failed restart (typo in 50_user.conf), transactions counted with nft monitor, probe
   packets from the gateway counted on a throwaway uplink qube's vif, Qubes' ip/ip6 qubes tables kept, normal start with
   the typo removed, AppArmor log checked for denials or complain-mode ALLOWED entries on lockdown.nft. Workstation:
   normal start and a failed restart on a throwaway whonix-workstation-18 qube if the pool has room; the host flavour
   (Non-Qubes, libvirt-dist marker) only in the namespace/container arm, as its lockdown is the same function.

## Non-blocking
4. Keep firewall_lockdown() as owner. Accepted (that is option A).
5. Non-executable file under /usr/share. Accepted; dpkg -c, file mode and lintian on the built .deb added.
6. Keep the nine statements and order. Accepted; the file keeps them in order and the namespace arm diffs the final
   ruleset of master and this revision.
7. nft --check of the static file in the dry-run suite. Accepted: a separate commit after the fix (the test needs the
   file), one test function in tests/test_firewall_dry_run.sh that runs the suite's own timeout wrapper with
   `nft --check --file usr/share/whonix-firewall/lockdown.nft`. It catches a broken file, not atomicity; atomicity stays
   in the proof.
8. "1 vs 7" in the plan. Accepted: report measured counts of `# new generation` lines from nft monitor per arm.
9-11. Wording of the plan. Accepted where it carries into the PR text (lead with what the user meets; "diagnostic
   output on stdout can make the ruleset invalid"; "a global flush would also remove unrelated tables").
12. Norms are Qubes', not Whonix's. Agreed; the only Whonix-specific evidence for the design is adrelanos's comment,
   and the repository's own layout and recent merged PRs (#10, #9, #8) set the style.

# Responses, REV-WHONIX-FW-23-PLAN round 2 (author Claude Opus 5.5)

## Blocking
1. Fallback decision and the "would fail the single commands too" claim. Accepted. PLAN.md option A no longer claims
   that equivalence. It now says: if nft cannot read the file, the lockdown installs no rules (the loaded ruleset
   stays; at boot nothing is loaded), the unit still fails and failed.status is still written. Dropping the
   one-by-one fallback is stated as a design decision in the visible PR text, so adrelanos decides it, and not only
   as a testing caveat. The namespace arms now run with lockdown.nft missing twice: once with nothing loaded and
   once with a populated ruleset.

## Non-blocking
2. firewall_lockdown() stays the owner, ${nftables_cmd} and failed-status handling stay. Accepted (option A).
3. Keep the nine statements and order, no global flush, compare with and without pre-existing tables incl. ip6 nat.
   Accepted: the namespace arms load a foreign table and an ip6 nat table first and diff the final rulesets of master
   and this revision.
4. Non-executable data under /usr/share, mode/ownership, AppArmor read-only, profile mode. Accepted: dpkg -c shows
   mode and owner, the rule is `r` only, and the live run records the profile mode (aa-status) with the log.
5. Reuse nft_syntax_check and assert_file_not_empty. Accepted in part: the test calls nft_syntax_check with
   nft_script set to the shipped file for that one call. nft_syntax_check already fails on a missing file, so
   assert_file_not_empty would only repeat that check.
6. Normal startup for all three flavours, container vs live coverage named. Accepted: gateway and workstation live,
   host only in the dry-run suite; the testing fold says so.
7-9. Wording. Accepted for the PR text ("Whonix-Gateway can briefly send packets that its firewall would normally
   block when a restart fails", "Loading a static file keeps diagnostic output out of the ruleset", "A global flush
   would also remove unrelated tables").
10. Norms. Agreed: the static-file preference is attributed to the linked comment; the rest are recommendations
    from the repository's code.
