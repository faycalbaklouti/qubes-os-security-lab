One edge case in `vchan/io.c:240-317`: a guest flipping ring indices between the wrapper check and `libxenvchan_*()` can still park `qrexec-daemon` in `evtchn_read`, leaving a `(null)` domain after `qvm-kill`. Calling `libxenvchan_*()` with `xenvchan->blocking = 0` inside the wait loop avoids that.

Live traces and patch: PROOF_URL

Written with AI assistance.
