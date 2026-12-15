`sender/webcam.py` logs an unsupported-port message when `untrusted_port_id != 'dev-video0'` without calling `sys.exit(1)`, continuing to stream `/dev/video0` under an untracked QubesDB path.

Exit non-zero immediately on unsupported port IDs (matching commit `4dcf565`).

Tested with unit tests (`4` fail on `main`, `5/5` pass with fix). Not tested live on a webcam.

Fixes QubesOS/qubes-issues#11380

Written with AI assistance.
