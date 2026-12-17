Fixed: the detach handler now marks the device "not attached" only once qubes.USBDetach succeeds. Any exception, including a paused backend, leaves it listed as attached. test_033 covers a failed detach, both with exit 1 and with a paused backend. On Qubes OS 4.3.2, when the backend was paused the device stayed listed, and detach worked after unpausing: PROOF_URL

Written with AI assistance (code, tests and live runs by Claude Opus 5.5, reviewed by GPT 6.3 Astra, reply drafted by Claude Opus 5.5 and checked by GPT 6.3 Astra).
