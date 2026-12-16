qvm-start-daemon and the domains widget read the power state of the qubes they handle when they start and after every qubesd restart. Each read costs one `admin.vm.CurrentState` call, though both tools first fetch `admin.vm.List`, which already reports each qube's state. The `connection-established` handler clears every existing VM object's cached power state. `refresh_cache()` uses the listed states only for new objects. 

Use the same reply for existing objects with no cached power state. Events can put the cache ahead of the list: `domain-pre-shutdown` sets "Halting" while qubesd still lists the qube as running. With caching off, `refresh_cache()` already discards the listed state.

Draft #445 conflicts here because it also rewrites `refresh_cache()`.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Written with AI assistance: AI agents found the problem, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in the CI image without a check by hand.
