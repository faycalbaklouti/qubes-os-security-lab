1. This fixes two bugs in how the qrexec daemon handles pending policy requests. One leaves a request hanging and its slot occupied; the other reads past the end of the pending request array when logging an unmatched connection.

2. A calling qube waits until timeout if a dom0 process kills its policy handler before it replies. The daemon also logs the wrong identifier for an unmatched connection from dom0 and reads out of bounds if all 256 slots are occupied.

3. The daemon handles signal deaths like other child exits, frees the slot, and refuses unanswered calls. If the handler already replied, it only logs the exit status. For unmatched connections, it logs the identifier supplied by the client.

4. The exit status follows the existing convention in `libqrexec/process_io.c`. The client's identifier is already checked for NUL termination and belongs to the connection being logged.

5. I'd check that killing a handler after it replies cannot cause a second response, that freed slots are reusable, and that the unmatched connection test covers all 256 slots occupied. I'd also ask whether the two fixes are in separate commits so they can be backported independently.

6. “Written with AI assistance: AI models found both bugs, wrote the patch, the tests and this text, and ran the tests in a container and on a Qubes OS 4.3.2 machine, with nothing checked by hand.”

7. Yes. I'd want to see whether the live tests covered both timings of the handler's death and whether the full-array test actually detected the out-of-bounds read before the fix.
