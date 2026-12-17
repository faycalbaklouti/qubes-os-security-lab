The handler now updates the cache only after `qubes.USBAttach` succeeds, so any exception leaves it unchanged, including `QubesVMNotRunningError` for a paused qube. `test_032` covers attach failures with exit code 127 and with a paused qube. On Qubes OS 4.3.2, a failed attach while paused no longer lists the device as attached, and retrying after unpausing works: PROOF_URL

Written with AI assistance (code, tests and live runs by Claude Opus 5.5, reviewed by GPT 6.3 Astra, reply drafted by Claude Opus 5.5 and checked by GPT 6.3 Astra).
