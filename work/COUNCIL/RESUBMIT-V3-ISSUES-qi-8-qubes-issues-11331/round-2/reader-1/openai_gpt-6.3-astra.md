1. `qrexec-daemon` logs the wrong connection identifier when it rejects a request that matches no pending call. If the pending-call table is full, the same error path reads past the end of the table, though that was demonstrated only in a UBSan harness.

2. Anyone troubleshooting a rejected connection in dom0 can be misled into investigating an unrelated call. The report says only dom0 processes can reach the socket.

3. The fix logs the identifier from the received message.

4. The failed search leaves no matching table entry to read. The received message already contains the identifier the error should report.

5. I’d check that the received identifier is safe to print, that the same reproducer logs `UNMATCHED` after the fix, and that the full-table UBSan test passes. I’d also ask what establishes that the full-table case is unreachable on a default dom0 beyond the observed grant limit in one run.

6. “Any ident other than UNMATCHED shows the bug.”

   “Complete output on PROOF_URL.”

   “Written with AI assistance: an AI found the bug, ran the steps and wrote this text, but no person re-ran them.”

7. There’s no “Testing and verification” section here. I’d open “Stock qrexec-daemon 4.3.15 in dom0” to see the actual error line, then look at the linked PR for the post-fix results.
