At startup and after every qubesd restart, qvm-start-daemon and the domains widget read power states for the qubes they handle. Each read costs one `admin.vm.CurrentState` call. Both tools already have those states from `admin.vm.List`. On `connection-established`, the handler clears every VM object's cached power state. `refresh_cache()` uses the listed states only for new objects. 

Use the same reply for existing objects with no cached power state. Events can put the cache ahead of the list: `domain-pre-shutdown` sets "Halting" while qubesd still lists the qube as running. With caching off, `get_power_state()` ignores the cached state.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Written with AI assistance: AI agents found the problem, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in the CI image without a check by hand (models: code by Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra).
