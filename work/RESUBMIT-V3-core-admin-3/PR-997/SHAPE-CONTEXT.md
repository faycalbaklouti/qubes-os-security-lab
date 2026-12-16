Context for the shape round on QubesOS/qubes-core-admin#997 (written by Claude Opus 5.5, lane RESUBMIT-V3-core-admin-3).

Tree under review: 0a3e698ab6af4112d8b9b214e3daf44ae83248a9 on main a9419362 (main is now fb2b66d8; the policy file hasn't changed since). It replaces the PR's head 6a5c0d0a (7 added lines: a three-line warning, a qube-to-qube deny and an extra @anyvm dom0 deny the file has for no similar service) with 4 lines that copy the qubes.ConnectTCP block directly above: a one-line warning in the form marmarek used in 9cc6050e ("WARNING: X has similar risks as Y"), an example, one @anyvm @anyvm deny line.

Symptom: once the UDP forwarding service of QubesOS/qubes-core-agent-linux#703 is installed, a wildcard allow in a policy file numbered above 90 lets one qube reach another qube's UDP ports, because 90-default.policy has an explicit deny for qubes.ConnectTCP and none for qubes.ConnectUDP. A call that matches no rule is already refused.

Repository precedent for a policy-only commit without a test: marmarek's 4b5ce64f "Add default policy for qubes.Notifications service" (one file, four added lines). style-check --kind shape: 0 failures, 0 warnings.
