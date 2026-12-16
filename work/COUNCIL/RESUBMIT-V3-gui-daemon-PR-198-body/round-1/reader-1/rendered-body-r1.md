A compromised qube with the microphone attached can keep receiving audio recorded after the user detaches it in dom0 by reading its record vchan slowly or not at all. On Qubes OS 4.3.2 with dom0 packages built from `main`, a qube reading 37 kB/s got all 5 s of audio played after detach. Detach took 64 s. A qube that stopped reading across detach and reattach got the 3 s recorded in between. With this change the qube got no audio in either case, and detach took effect within 30 ms. Qubes OS 4.3 is affected as well.

With the default `-b`, pacat-simple-vchan waits inside `libvchan_write()` while the qube doesn't read. It misses the QubesDB change on detach, so the recording stream stays connected.

The record vchan is now non-blocking. `send_rec_data()` writes what fits, and `vchan_rec_callback()` sends the queued audio when the qube reads. The main loop can then handle detach. `-b` still discards nothing while the queue has room, which is why 9795a4e made blocking the default (QubesOS/qubes-issues#8887). Checking QubesDB before each blocking write would stop the audio but still block the main loop while the qube doesn't read.

The playback vchan is also non-blocking so reads can't stall the main loop. Reads already wait for data readiness, so behaviour is unchanged for qubes following the protocol. This follows from libxenvchan's code; no test showed a blocked playback read on `main`.

 After a long stall, the qube first gets queued audio up to the stream's `maxlength` (4 MiB with PipeWire, about 24 s). After 35 s without reads, the qube got 4,777,984 bytes, against 608,256 on `main`.

The `-b` help line still says "always block on vchan I/O". `-b` still waits for the qube rather than discarding audio. Should the wording change?

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Fixes QubesOS/qubes-issues#11368

Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on bare-metal Qubes OS 4.3.2, with nothing checked by hand.
