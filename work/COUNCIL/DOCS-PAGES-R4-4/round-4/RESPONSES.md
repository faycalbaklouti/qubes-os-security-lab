# DOCS-PAGES-R4-4 round 4: responses

Writer of the changes: Claude Opus 5.5 (writer gate of 15 Dec; Fable 5.2 and Fable 5.1 unavailable). Every point was checked against the page and the source it names before the change. All changes are in the combined docs.patch.

Valid critique: GPT 6.3 Astra, 5 blocking and 6 non-blocking points. Gemini 4 Neon and Gemini 4 Carbon timed out.

## Blocking

1. Mirage lead, line 26 and line 279, isolation claim and scope. Accepted. Fixed: the lead says that the tests of this audit found no path, that none of 13 kinds of crafted packets from the simulated OpenBSD interface reached an app qube, and that those tests used in-memory stand-ins. The exceptions and the link to section D stay. Line 26 now speaks of the first-pass results and notes that sections A and B also cite later live runs. The conclusion at line 279 is limited to the model tests.
2. Mirage line 262, "attached xbf0 and xnf0 to the Mirage backend". Accepted. Trace 65 lines 110 and 122: `xbf0 at xen0 backend 0` and `xnf0 at xen0 backend 478`, and 478 is the Mirage domain (line 33). Fixed: the disk is attached to dom0 and the network interface to Mirage.
3. Mirage line 287, "rebuilt reproducibly". Accepted. Line 250 says that a second build of `qubes_firewall_v2_full.xen` was not done. Fixed: "Two builds of the firewall image without the ring patch gave the same hash, and the combined image with the ring patch was built once."
4. Mirage line 368, the sysctl line. Accepted. Fixed: "It needs `net.inet.ip.forwarding=1` in `/etc/sysctl.conf`", with a link to the hardening section for the runtime command.
5. #9717 conclusion, "small and low-risk ... for both uid=1000 and root". Accepted. Section 4.2 keeps `xen_privcmd.unrestricted` until the last patch, `0005`, and the vchan-xen#49 record shows a qube that doesn't boot (old libvchan, restricted privcmd) and a missed peer death (new libvchan, kernel without the ioctl). Fixed: the conclusion says what the tested guests showed, that a deployment has to follow the order of section 4.2 with the removal last, and why, with a link to the record. "low-risk" and "worth deploying first" are gone.

## Non-blocking

1. Mirage lines 5 to 9. Accepted: "The audit found three problems in stock Mirage ... The first two come from the flip".
2. Mirage "the own X of Y". Accepted, in all nine places (for example "the IP of mirage-firewall itself", "the `xnf0` of the HVM itself"). "the VM facing the internet" is now "the internet-facing qube".
3. Mirage lines 19 and 233. Accepted: #243 and #244 are linked directly, and line 233 says that the audit ran the scripts, which are not published.
4. #9717 lead. Already changed after round 2: it starts with the main clause.
5. #9717 lines 139 and 421. Accepted: "The live test reproduced point 1 below before the fix and showed that the fix prevents it", and the grant-aliasing consequence is marked as the result of the source analysis of section 2.3.
6. #9717 "nested Xen" and "GUI qube". Accepted: the environment is "Xen 4.19.6 under KVM" in the prose and in the two headings (old anchors kept), and "GUI qube" is "interface qube" in all eight places. Log and script names keep their words.
