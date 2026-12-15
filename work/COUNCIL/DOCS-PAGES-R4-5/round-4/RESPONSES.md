# DOCS-PAGES-R4-5 round 4: responses

Writer of the changes: Claude Opus 5.5 (writer gate of 15 Dec; Fable 5.2 and Fable 5.1 unavailable). Every point was checked against the page and the source it names before the change. All changes are in the combined docs.patch.

Valid critique: GPT 6.3 Astra, 4 blocking and 7 non-blocking points. Gemini 4 Neon and Gemini 4 Carbon timed out.

## Blocking

1. Bare-metal summary line 54, "0 of 5 blocked, 3 of 3 allowed". Accepted. Trace 65 says "Blocked ... 0/5 leaked" and "Allowed ... 3/3 received". Fixed: "Blocked: 0 of 5 passed. Allowed: 3 of 3 passed." The manifest had the same wording and now says "0 of 5 blocked packets passed and 3 of 3 allowed ones did".
2. Bare-metal line 123, "Neither gateway sent IPv6 or non-WireGuard frames". Accepted. Trace 63 counts ARP frames from the gateway. Fixed: "On bare metal the gateways sent only ARP and WireGuard frames."
3. PC-control, the Windows limits. Accepted. The proofs for qubes-core-agent-windows#20 and #21 ran a real Windows 11 qube on bare-metal Qubes OS 4.3.2. With stock QWT 4.3.0, OpenURL started Calculator and an Administrator cmd.exe, and OpenInVM ran a .bat file. Fixed: the summary says that only the first path was shown live in this suite, and that the QWT path was later shown in a real Windows qube. Path 3 links both records and says that the #21 test checked the explicit-editor fix, not the blocklist modeled here.
4. PC-control rows of suites 13 and 14. Accepted. The suite 13 record lists 01/03-HIGH (now advisories/retracted/RETRACTED-03) and 02/19 (now RETRACTED-19). The suite 14 entry 06 in folder 01 was the forwarding report (now RETRACTED-06), and the current 01/06 is netback. Fixed: the rows name the retracted reports with links, and link 04, 05-MEDIUM and 07 in folder 01 by file.

## Non-blocking

1. Bare-metal lead, microphone test. Accepted: the condition (a reader that reads slowly or stops) and the test source (known audio through the PipeWire dummy output, Trace 57 line 6) are in the lead.
2. "closed the three caveats". Accepted: "followed up on three results", in the lead and in the heading (old anchor kept).
3. "Sound" for the audio policy. Accepted: "No write privileges. A stale tag can expose disposable metadata." in the table, and the same in the section, with a link to the stale-tag section.
4. Not-sent definition of "Sent". Accepted: "Reported upstream by issue, pull request or mail. The entry says where." The Linux entries point to the manifest's list of mails, and Whonix #21 and #22 are linked.
5. Not-sent process wording. Accepted: "checked again against", "Not sent: there is no attacker", "Not sent: the failure is local", "the AF_UNIX socket of the proxy itself".
6. PC-control "lane" in prose. Accepted: "suite" in all prose, with the folder names `lane-NN` unchanged.
7. PC-control old title anchor. Accepted: `<a id="cross-boundary-program-counter-pc--rip--eip-control-proof-suite">` keeps it.
