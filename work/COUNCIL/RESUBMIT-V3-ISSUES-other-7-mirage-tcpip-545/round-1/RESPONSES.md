# RESPONSES round 1 (plan) - mirage/mirage-tcpip#545

## BLOCKING
1. Driver effect stated as observed. ACCEPTED. The text will say that mirage-net-xen 2.1.9 catches and logs callback exceptions in `rx_poll` according to its source (permalink lib/netif.ml#L861-L873 at 03d7ac1), and that no unikernel or driver was run. FACTS.md now marks it "from reading the source, not run".
2. Patch offered without end-to-end proof. ACCEPTED. The body won't mention a patch or a PR at all, so it stays a bug report. The bounds-check patch stays on the proof page, and the proof README already labels it "offered for discussion only".

## NON-BLOCKING
1. Maintainer-preference links. ACCEPTED. The plan's evidence line now links #513, #530, #537 and #446. These are examples of how maintainers write issues here, not a stated requirement, and the plan now says so.
2. Opening sentence. ACCEPTED. The body opens with what the IPv6 stack does in plain words. The caller and its permalink come in the next sentence.
3. List vs trace. ACCEPTED as proposed. The parallel list names the six packet shapes with no exception text. The exceptions appear only in the fold.
4. Fold content. ACCEPTED. One plain fold holds the tested revision line, the command, the six FAIL lines and the T7 control PASS. The patched run (run B) and the build narration stay on the proof page.
5. "still pins". ACCEPTED. The downstream claim is deleted, and FACTS.md forbids mentioning 2.1.5 or qubes-miragevpn.
6. Conditional offer. ACCEPTED. No offer of any kind. The internal PR pause isn't mentioned.
7. AI sentence. ACCEPTED. The last line is "Written with AI assistance: AI models found the bug, wrote and ran the harness and wrote this text, with nothing checked by hand." Nothing was checked by a person, so nothing manual is claimed. The pipeline writes the per-step model table into the proof page from the item's models field.
8. Freshness checks. ACCEPTED. They stay internal. The body states only the tested revision, inside the fold.
