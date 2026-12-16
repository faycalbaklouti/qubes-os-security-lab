1. This reports four bugs in mirage-qubes: two that break normal qrexec and clipboard use, and two that raise exceptions on malformed messages. It points to #84 for the proposed fixes and #85 for the remaining design questions.

2. Unikernels reading multiple lines from a qrexec stream get empty strings after the first line. GUI unikernels can't receive clipboard pastes from dom0. A malformed QubesDB path or negative message length can also raise an exception. In the qrexec case, that can terminate the connection or the unikernel.

3. The author proposes three small fixes and a length check in #84. The exact changes are not stated.

4. The report explains the causes of all four bugs. Why the proposed fixes take their particular form is not stated.

5. I'd check that consecutive reads preserve legitimate blank lines, that clipboard decoding matches what gui-daemon sends, and that malformed messages fail cleanly across all three protocols. I'd also ask whether any of the decisions left to #85 affect the correctness of #84.

6. I would have skimmed these sentences:
   - “There is no workaround.”
   - “Written with AI assistance: AI models found the bugs, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open “Lines from a test unikernel built against main, on bare-metal Qubes OS 4.3.2” to see which failures were reproduced through normal use and which required deliberately malformed messages.
