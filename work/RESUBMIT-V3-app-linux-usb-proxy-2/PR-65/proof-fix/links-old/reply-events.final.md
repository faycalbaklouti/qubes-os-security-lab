Yes, the attach and detach handlers update the cache only after the call succeeds. During the call, the QubesDB watch holds that port's cached value. When the call ends, the usual comparison covers any deferred changes, including a device unplugged mid-call. One gap is left: the watch can report an attach on an uncached port it first sees during the call, and the caller then reports the same attach.

On Qubes OS 4.3.2, the frontend saw 5 device-attach and 5 device-detach events in 5 attach and detach cycles, versus 10 device-attach events without the hold. Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c11d1225e595d6ae719a1c49dcf2cedff1fe3556/proofs/QubesOS__qubes-app-linux-usb-proxy__65-review-17dec/README.md

Written with AI assistance (code, tests and live runs by Claude Opus 5.5, reviewed by GPT 6.3 Astra, reply drafted by Claude Opus 5.5 and checked by GPT 6.3 Astra).
