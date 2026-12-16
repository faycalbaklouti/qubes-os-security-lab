# RESPONSES, round 1 (plan), author Claude Opus 5.5

Critic: GPT 6.3 Astra (one valid critique, 4 blocking, 7 non-blocking). The critic chose option A, as the plan did.

## BLOCKING

1. Kicksecure to Whonix-Workstation not tested. Accepted. Added as live case 4 in PLAN.md (Debian 13 Xfce template with the `kicksecure` feature, as in the earlier proof), checking that `sdwdate-gui-client` stays and `anon-vm` appears only at shutdown. The scratch harness already covers it as scenario D: with the change, `sdwdate-gui-client` only while running, `anon-vm,sdwdate-gui-client` after shutdown.
2. `gui-events-max-delay` not checked on cancel. Accepted. Every live step now prints the feature, and case 5 (change and change back while running) starts with it absent. The harness shows the difference: add-ons at main leave it at 100 after change-and-back, the change leaves it unset (scenario E).
3. Installed source files instead of the shipped packages, no lint. Accepted. The live arms install RPMs built from each add-on's `rpm_spec/*.spec.in` at the pinned commits (main, change, main again) and restart qubesd after each install. Lint was run: `PYTHONPATH=test-packages python3 -m pylint` 10.00/10 and `black -l80 --check` clean for both add-ons, on main and on the change (logs in the proof folder).
4. Named disposable and qubesd restart with a pending change missing. Accepted. Added live cases 7 and 8. The harness covers the restart path as scenario G (with add-ons at main, `domain-load` on the running qube already drops the tags it had just added; with the change, nothing changes until shutdown).

## NON-BLOCKING

1. Guard placement, no other changes. Accepted; that is the diff (4 lines per add-on, in the existing handler, before the tag helper, with a two-line comment).
2. "Can't disagree" overstates. Accepted; PLAN.md now says both extensions use the same power-state check as core-admin.
3. CI also has build jobs. Accepted; wording fixed.
4. Expected policy result. Accepted; case 1 records `qubes.GetDate` before and right after the switch with the expected result per arm, and `qubesdb-read /qubes-base-template` for the running template.
5. Sentence shape of the problem statement. Accepted for the reply text; PLAN.md is internal.
6. Lead the reply with the result. Accepted.
7. Ask a direct question instead of an indirect offer. Accepted: the reply will ask "Should I open the two add-on PRs and close this one?" and use the parenthesized disclosure for comments.

Diff size: unchanged by this round (`1 file changed, 4 insertions(+)` in each add-on).
