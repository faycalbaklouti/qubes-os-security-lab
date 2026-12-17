The handler now marks the device "not attached" only after qubes.USBDetach succeeds; on any exception it stays listed as attached. test_033 covers detach failures on exit 1 and with a paused backend. On Qubes OS 4.3.2, the device stayed listed while the backend was paused and detached after unpausing: PROOF_URL

Written with AI assistance (code, tests and live runs by Claude Opus 5.5, reviewed by GPT 6.3 Astra, reply drafted by Claude Opus 5.5 and checked by GPT 6.3 Astra).
