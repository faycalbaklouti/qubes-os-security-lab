Yes, the cache changes only after the call succeeds. During the call, the QubesDB watch holds that port's cached value, so it sends no second event. When the call ends, the usual comparison covers any deferred changes, including a device unplugged mid-call. One gap is left as before: an attach that starts in the milliseconds between a plug and the QubesDB watch still sends one extra device-attach.

On Qubes OS 4.3.2, the frontend saw 5 device-attach and 5 device-detach events in 5 attach and detach cycles, versus 10 device-attach events without the hold. Proof: PROOF_URL

Written with AI assistance (code, tests and live runs by Claude Opus 5.5, reviewed by GPT 6.3 Astra, reply drafted by Claude Opus 5.5 and checked by GPT 6.3 Astra).
