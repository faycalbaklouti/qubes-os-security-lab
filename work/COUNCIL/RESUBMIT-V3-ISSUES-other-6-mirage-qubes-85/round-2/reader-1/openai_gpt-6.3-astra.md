1. The author wants our guidance on which remaining input checks from #83 to implement after #84. The questions cover message and line length limits, connection failures, and malformed qrexec messages.

2. A peer qube can make a Mirage unikernel wait for a large message or buffer a line indefinitely. A failed connection or malformed handshake could terminate the unikernel, and a short exit code raises an exception. Only the buffering and waiting behavior was reproduced.

3. No new change is proposed for merging yet. The issue presents several options and asks which ones we want implemented.

4. The author distinguishes trusted dom0 and GUI peers from potentially untrusted qrexec peers. That distinction could justify limiting only qrexec messages. A separate line limit would need to accommodate valid lines spanning several messages.

5. I'd check what message sizes the qrexec protocol permits, whether existing callers rely on longer lines, and whether connection failures can be contained without losing error information. I'd also ask whether returning `Eof` for a malformed exit code could make a failed service look successful.

6. I would have skimmed these sentences:

   > #84 proposes fixes for the three parsing bugs from #83 (read_line, clipboard decoding, 64-byte QubesDB paths) and rejects negative body sizes in `Msg_chan.recv`.

   > Since #45, `RExec` closes the connection on unknown messages instead of raising.

   > Written with AI assistance: AI models read the code, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.

7. There is no “Testing and verification” section. I wouldn't open “Decisive lines from the live test” on the first pass. The visible text already tells me which cases were reproduced, at what sizes, and which remain unverified. That's enough to discuss the design.
