BLOCKING: none

NON-BLOCKING:
- Remember the selected key’s own capabilities, clear them on RESET and refuse incompatible operations before prompting, without closing the connection. | The diff does only that, with the corresponding configuration note and regression tests.
- `GpgServer.setkeydesc()` owns selection in `splitgpg2/__init__.py:836`, shared by SIGKEY and SETKEY at lines 822 and 827. Initialization and RESET clear it at lines 290 and 721. | Keep the single filter at lines 867–876 and its two callers at lines 974 and 1013. Neither duplicates the lookup or schedules another prompt.
- Searched both supplied modules for capability parsing, keygrip validation, error replies, timers and key generation. | Keep `BaseKeyInfo.capabilities`, `update_keygrip_map()`, `verify_keygrip_arguments()`, `GPGErrorCode` and `fake_respond()`. The repeated grip listings at `splitgpg2/test_server.py:606–609,643–646` are justified: `generate_key(client=False)` returns generation status, not keygrips.
- `splitgpg2/test_server.py:603–666` exercises observable protocol behaviour. | Delete neither test. `test_015` checks refusals, reselection, connection survival and RESET. `test_016` checks forwarding to the agent, not successful decryption. The recorded mutations show that both catch regressions. Neither merely exercises a guard.
- `splitgpg2/__init__.py:873` says GnuPG tries every RSA key. The supplied trace establishes that it tries another key after refusal. | The word “every” overstates the evidence. This does not justify changing the tested implementation.
- The new restrictions apply to known keys regardless of algorithm. Dual-use keys remain usable both ways, and unknown keys remain unchecked when `allow_keygen` permits them. | No unrelated operator, default, timer or existing test changes. Keep the recoverable error: the recorded `Filtered` variant breaks hidden-recipient decryption.

CHOICE: n/a

VERDICT: ship
