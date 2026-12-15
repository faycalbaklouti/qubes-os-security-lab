1. The smallest fix is one `qubes.ConnectUDP * @anyvm @anyvm deny` line in `qubes-rpc-policy/90-default.policy`, so that a later wildcard `allow` can't open the service. The diff does that and adds two things. One is a one-line warning in the "similar risks as" form from 9cc6050e (`qubes.VMRootShell`, `qubes.VMExecGUI`, lines 90 and 115 of the main file). The other is a parseable example in the form of `qubes.ConnectTCP`'s at line 21. Both follow the shape the file uses for this service family. Neither changes how any call is decided.

2. `qubes-rpc-policy/90-default.policy` owns the state, and it is the only file the diff touches. The decision is made at one place: the new line 26 of `90-default.policy`. Lines 24-25 are comments and line 27 is blank. The diff has no second place that computes, filters or schedules the decision. I checked `git grep -i 'ConnectTCP\|ConnectUDP\|90-default'` on the checkout, whose tree matches TREE.txt (`0a3e698a`). Neither `Makefile` (install at lines 162-163, service copy at line 173) nor `rpm_spec/core-dom0.spec.in` (lines 297, 575, 587) needs a change. `qubes.ConnectUDP` isn't a dom0 service, and the policy file is already installed and listed.

3. The `qubes.ConnectTCP` block at lines 17-22 of `90-default.policy` is the existing idiom, and the patch copies its column layout and example form. I also looked at the legacy per-service file `qubes-rpc-policy/qubes.ConnectTCP.policy`. Neither `Makefile` nor the spec installs it, and marmarek's 4b5ce64f (`qubes.Notifications`) added no legacy file, so the patch is right not to add one either. I found no test fixture that checks the default policy lines. Searches run: `git grep` for the service names and `90-default` over the whole tree, `ls qubes-rpc-policy`, and `git log` on both policy files.

4. I would delete no hunk. The example line could go, which is option D in the plan. But the TCP warning above it only talks about TCP ports, and the file gives each related service its own example, so keeping the line matches the file. The patch adds no tests, so no test only checks a guard instead of behaviour.

5. The only change beyond the bug is the one intended. With #703 installed, a wildcard `qubes.ConnectUDP` `allow` in a policy file numbered above 90 no longer matches between qubes. Rules in files numbered below 90, and calls to dom0, behave as before. Nothing else changes: no other policy line, default, operator, test, packaging step or public API.

BLOCKING: none
NON-BLOCKING:
- The PR text must say the rule only matters once QubesOS/qubes-core-agent-linux#703's service is installed, and it must not claim a dom0 deny | The PR description says both, as FACTS.md and PLAN.md already require.
- The line names a service that isn't merged yet | Before pushing, recheck that #703 still uses the name `qubes.ConnectUDP` and the `+PORT` argument, as push.md already says.
CHOICE: n/a
VERDICT: ship
