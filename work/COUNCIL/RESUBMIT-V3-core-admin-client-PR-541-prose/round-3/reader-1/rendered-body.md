qvm-start-daemon and the domains widget read the power state of the qubes they handle when they start and after every qubesd restart. Each read costs one `admin.vm.CurrentState` call despite `admin.vm.List` already returning those states. The `connection-established` handler clears every VM object's cached power state. `refresh_cache()` uses the listed states only for new objects. 

Fill existing objects' empty caches from the same reply. Events can put the cache ahead of the list: `domain-pre-shutdown` sets "Halting" while qubesd still lists the qube as running. With caching off, `get_power_state()` ignores the cached state.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Written with AI assistance: AI agents found the problem, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in the CI image without a check by hand (models: code by Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra).
