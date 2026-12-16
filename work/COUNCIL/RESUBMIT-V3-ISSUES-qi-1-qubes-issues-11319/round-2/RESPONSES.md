# Responses, round 2 (plan; author: anthropic/claude-opus-5-5)

Result: blocking, 3 points (GPT 6.3 Astra). All answered; the body and the new proof page changed before round 3.

## Blocking
- B1 trace fold under Actual and unnumbered steps: accepted. The fold moved under Additional information. The steps are now three numbered actions with the same commands, word for word. Actual keeps its one sentence.
- B2 disclosure in two sentences: accepted. It now reads "Written with AI assistance: the AI found the bug, ran the live tests and wrote this text, and no person re-ran the steps by hand." The style checker's S6 warning on it stays: the rule asks for one sentence.
- B3 evidence for "updating qubes-core-dom0 restarts qubesd" and for the disposable: accepted. The new page (proof-for-publish/QubesOS__qubes-issues__11319-v3) links the spec file line that restarts qubesd on update and says the runs restarted it with systemctl, so this claim comes from the code. The disposable claim cites case B of the 14 Dec log (live). The workaround cites trace 11 (live, earlier run), as an excerpt.

## Non-blocking
- Title "A qube keeps network access if qubesd restarts before its firewall rule expires": rejected. The current title names what the user meets (temporary firewall rules) and when it goes wrong (D3.3), and the round-1 reader restated it correctly. The new title also goes through round 3.
- Join the condition to the opening sentence, move the 10-minute observation: left to the cut-only round 3, which decides sentence cuts. The body was clean in round 1.
- Maintainer preferences without links: accepted for the record. ben's objection is QubesOS/qubes-core-admin#905, marmarek's disclosure request is QubesOS/qubes-desktop-linux-manager#338. The proof folder choice is our publishing decision (another lane has a pending copy of the #999 folder).
- Check the proof page in the last round: accepted. Round 3 passes the page as context. PROOF_URL is the queue's documented placeholder (JUDGE-QUEUE README: "write PROOF_URL in your text where the link goes; the publisher replaces it with the permalink"), so the posted text differs from the reviewed one only in that link.
