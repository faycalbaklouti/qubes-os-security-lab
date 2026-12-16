Qubes Update stops showing later results when a qube's update agent reports infinite progress. On 4.3, that qube's row stays at its last progress with no result icon, but the dialog still reaches "Update finished". On `main`, the page stays at "Update in progress..." with Next disabled. A broken or hostile template can send infinity through `qubes-vm-update`.

Converting infinity to an integer raises an uncaught `OverflowError` in the progress handler. The coroutine reading `qubes-vm-update`'s stderr exits, losing every later line. Catch it alongside other parse errors. A range check or clamp would also change finite values that don't stop the reader.

[collapsed: Testing and verification]

[collapsed: Official package, GUI log]

[collapsed: Unit test and CI]

Related to QubesOS/qubes-core-admin-linux#250

Written with AI assistance: AI models found the bug, wrote the patch, the test and this text, ran all tests and reviewed the code, with nothing checked by hand.
