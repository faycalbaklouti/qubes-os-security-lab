Qubes Update stops showing later results when a qube's update agent reports infinite progress. On 4.3, that qube's row stays at its last progress with no result icon, but the dialog still reaches "Update finished". On `main`, the page stays at "Update in progress..." with Next disabled. A broken or hostile template can send such a value, and `qubes-vm-update` passes it on.

Converting infinity to an integer raises an uncaught `OverflowError` in the progress handler. This stops the coroutine reading `qubes-vm-update`'s stderr, losing every later line. Catch `OverflowError` alongside other parse errors. A range check or clamp would also change finite values that don't stop the reader.

[collapsed: Testing and verification]

[collapsed: Official package, GUI log]

Related to QubesOS/qubes-core-admin-linux#250

Written with AI assistance: AI models found the bug, wrote the patch, the test and this text, ran all tests and reviewed the code, with nothing checked by hand.
