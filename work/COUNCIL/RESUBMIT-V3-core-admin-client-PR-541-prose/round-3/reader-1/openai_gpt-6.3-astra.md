1. `qvm-start-daemon` and the domains widget make redundant calls to qubesd at startup and after reconnecting. The change reuses power states already returned by `admin.vm.List` for VM objects that have lost their cached state.

2. Both clients make one extra `admin.vm.CurrentState` call per qube they check, even though they already have the information. The text doesn't say how much delay this causes users.

3. `refresh_cache()` fills empty power state caches on existing VM objects from the list reply, just as it already does for new objects.

4. Filling only empty caches preserves newer information received through events. For example, a qube may already be halting even though the list still reports it as running.

5. I'd check that reconnecting clears stale states before the list refresh, that an intervening event takes precedence over the list, and that disabling caching still forces a fresh read.

6. “Written with AI assistance: AI agents found the problem, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in the CI image without a check by hand (models: code by Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra).”

7. Yes. I'd want to see the before and after call counts for both clients and whether the tests cover reconnects and the `Halting` case.
