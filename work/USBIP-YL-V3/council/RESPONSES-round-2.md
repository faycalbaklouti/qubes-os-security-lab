# Responses, council USBIP-YL-reply-v3 round 2 (mail, reply-v3.txt draft of 13:18 UTC)

Round result: incomplete. Only ai-gateway/gemini/gemini-4-neon returned a critique. openai/gpt-6.3-astra and
anthropic/claude-fable-5-2 returned only an opening line with no sections (no points to answer), and
ai-gateway/gemini/gemini-4-carbon returned an empty answer after 14 s. Round 3 re-runs the council on the revised text.

## Gemini 4 Neon, BLOCKING

1. PUBLISH_SHA placeholder and D6 9a. Rejected as a text change, accepted as a send condition. I have no tracker
   credentials, so the judge publishes the proof folders and replaces PUBLISH_SHA before sending (queue item
   `proof` and `notes`; the brief allows the placeholder). Every figure in the revised text is on the linked
   README: the base 09a36f3815fa ("How it was run"), 3 runs per case ("Results"), each UVC/UAC1/SG outcome (table
   rows), the 1-of-2 packet case (paragraph 2 and the table row), and the vhci disconnect with fresh attach (a new
   note added to the README for all three malformed UVC cases).
2. Incomplete test descriptions, missing SG reject case, no KASAN result. Accepted: the text now gives the buffer
   sizes ("offset 4097 of a 1024-byte buffer", "a 4-byte UAC1 frame at offset 100 of a 100-byte buffer"), adds the
   SG ISO IN reply at offset 4097 (table: mainline status 0, 64 bytes; v3 status -71, 0 bytes; usbmon `-71:0:0`),
   and states "v3 had no KASAN report" (0 of 33 v3 runs). The out-of-bounds statement is limited to the UVC and
   UAC1 replies, because mainline shows no out-of-bounds read for the SG reply.
3. Ambiguous "on v1" and passive "should be taken". Accepted in part: the sentence is now "Our RFC v2 2/4 breaks
   your SG ISO IN request, as you reported, so we withdraw our 2/4 in favour of your patch." I did not adopt "as you
   pointed out in your v1": his v1 commit message mentions our RFC v2 2/4 but not the SG breakage; the V1 lane
   records the report as a mail he addressed to us. I kept "your SG ISO IN request" instead of "unpadded SG ISO IN
   requests" because we tested exactly his request, not the class.
4. Centre-embedded clause, "comes back", "every frame". Accepted: split into "When a UVC reply returns 1 of the 2
   submitted packets, mainline completes the URB with status 0 and uvcvideo resubmits it with 1 packet." and "With
   v3 the URB and both frames fail with -EPROTO and error_count 2." I wrote "uvcvideo resubmits it" rather than
   "mainline ... resubmits it", because the driver resubmits the URB, not vhci_hcd.

## Gemini 4 Neon, NON-BLOCKING

1. Disconnect scope. Accepted: "In all three bad UVC cases, vhci drops the connection and a fresh attach streams
   normally." (table: fresh attach 5/5 frames 3/3 in the frame 0, frame 1 and packet-count rows; serial logs show
   "first device removed after the error"). README note added.
2. Opening of the test sentence. Accepted: "We tested v3 against mainline 09a36f3815fa in a KASAN guest with a fake
   USB/IP server, 3 runs per case."
3. Lexical drift in the last result sentence. Accepted: "Normal UVC streaming, UAC1 capture and your SG request
   still work."
4. Bare URL. Accepted: "Logs and harness:" on the line above.
5. Repeated To:/Cc: lines and a long References: line. Rejected for the text: `recipients.txt` and the header block
   are the plan for the judge, as in the V1 and V2 items; the send goes through `planned/hsend-command.txt`, which
   passes each address as an option and the References IDs as separate arguments, and hsend.py builds the headers.
