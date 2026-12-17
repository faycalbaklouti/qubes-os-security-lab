Yes. The cache now changes only after the call succeeds. While the call runs, the QubesDB watch keeps the cached value for that port, so the caller sends the only event. When the call ends, any change held back in the meantime, such as a device unplugged during the call, goes through the usual comparison.

On Qubes OS 4.3.2, 5 attach and detach cycles gave the frontend 5 device-attach and 5 device-detach events. Without the hold, the same cycles gave 10 device-attach events. Proof: PROOF_URL

Written with AI assistance (code, tests and live runs by Claude Opus 5.5, reviewed by GPT 6.3 Astra, reply drafted by Claude Opus 5.5 and checked by GPT 6.3 Astra).
