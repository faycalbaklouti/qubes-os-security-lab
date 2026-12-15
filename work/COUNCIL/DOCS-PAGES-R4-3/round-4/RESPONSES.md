# DOCS-PAGES-R4-3 round 4: responses

Writer of the changes: Claude Opus 5.5 (writer gate of 15 Dec; Fable 5.2 and Fable 5.1 unavailable). Every point was checked against the page and the source it names before the change. All changes are in the combined docs.patch.

Valid critique: GPT 6.3 Astra, 7 blocking and 7 non-blocking points. Gemini 4 Neon and Gemini 4 Carbon timed out.

## Blocking

1. aws-qubes-lab.md, package chronology. Accepted. Trace 52 (2026-12-10T15:57:01Z) and Trace 54 (2026-12-10 17:21:46 UTC) record xen-hypervisor-4.19.6-7.fc41 and qubes-gui-daemon-4.3.20-1.fc41 installed. Trace 54 shows qubes-db-dom0-4.3.3-1.fc41. The base page had the same stale statement. Fixed: the 9 December versions are dated, the installation by 10 December is recorded with both traces, qubes-db 4.3.4 is still listed as not installed then, and "no live test ran with those packages" is limited to the traces up to 45.
2. Audio page line 52, "verified on bare metal in Trace 59". Accepted. Trace 59 lines 122-123 say that the live audio vchan step did not run. Fixed: Trace 59 verified the `/qubes-audio-domain-xid` value of a client, not the audio connection.
3. Audio page, the dom0 check. Accepted. The base grep needs `sys-audio` before the flagged word, while policy lines put the service first. A local test with the policy lines quoted on the page showed that the old grep finds only the `@adminvm` wildcard line, and that the new grep lists all event and GetAll rules of sys-audio and skips comments. Fixed: the command is replaced, and its comment says which listed lines need action. This is the one change inside that base block.
4. core-wg, "with the injected test config from above imported". Accepted. The PR #2 record, line 22, says the fixed mkvpn.sh refuses the bad configs and that the gateway test used a hand-packed tar. Fixed: the refusal at packing time is the reader's check, and the console step is described as the record's separate gateway test.
5. uncovered-territories, #715 tag and heading. Accepted. docs/submissions.md lists qubes-core-agent-linux#715 as `sec:mid` (changed 14 Dec 21:05, manifest line 592). Fixed: the entry moved to "Security findings", the tag reads `[sec:mid]` since 14 December, and the precondition from the proof was added (a qube allowed to call qubes.OpenInVM on the target).
6. uncovered-territories, 331,936 combinations. Accepted as a real gap. The raw matrix (lab record EXP-U7/policy-matrix/matrix-lab.json) has 176 services, 41 sources and 47 targets. All 41 sources are also targets, and calls from a qube to itself were not evaluated: 176 x (41 x 47 - 41) = 331,936. The allow, ask and deny counts 2,003 + 10,337 + 319,596 add up to that total. Fixed: the page says "leaving out calls from a qube to itself".
7. uncovered-territories, "Verified but not sent". Accepted. Fixed: the two items that were in fact sent (Xen viridian, HPET and PoD fixes, and xenvif.sys) moved to "Same-day kernel and Xen work", and the heading is now "Not submitted". Each remaining entry states its own evidence.

## Non-blocking

1. uncovered-territories lead and navigation sentence. Accepted: the main clause comes first, and the two sections are linked in one sentence.
2. The #11202 comment. Accepted: linked directly (issuecomment-7658203582, as in the manifest).
3. The 24 s sentence. Kept: it is the base statement, and the next paragraph gives the KVM and bare-metal numbers from the proof.
4. "There is no command or argument injection" and "can't inject". Accepted: "The source review found no ..." and "In an ASan/UBSan harness, ... could not ...".
5. Audio page terms and the listener step. Accepted: "no qrexec services between qubes", "changes of the domain ID across restarts", and "Start an event listener in sys-audio, then set and unset a dummy feature with this command in dom0". The lead was rewritten in round 2.
6. core-wg lines 5, 25 and 42. Accepted: "The risk comes from importing a .conf file that someone else wrote ...", "this bug can't reach you", and the note on finding 8 starts with the fact.
7. uncovered-territories lines 252, 269 and 298. Accepted: "R4.3.2 doesn't ship this code: it has its own check instead, Qubes patch 0011", "This result has not been independently verified", and "Eight proposed changes to Xen staging".
