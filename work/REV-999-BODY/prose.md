A temporary firewall rule stays in force past its expiry if qubesd restarts before the rule expires, or if a disposable inherits the rule from its disposable template. `qvm-firewall` then no longer lists the rule, but the net qube keeps applying it.

Security grounds: a compromised qube keeps the network access that an expired accept rule gave it. Temporary rules are opt-in (Qube Settings can grant full access for a set time). The restart case needs no more than an update of `qubes-core-dom0`, which restarts qubesd. I reproduced both cases on Qubes OS 4.3.2: pings from the qube kept passing after the rule had expired.

Only `Firewall.save()` starts the timer that removes an expired rule, so nothing starts it for rules loaded after a restart or cloned into a disposable. Loading and cloning now start the timer too. The timer callback skips a qube removed in the meantime instead of failing with a traceback. It calls `save()` without reloading the file first, because reloading would lose a disposable's cloned rules. Saving now drops expired rules from `self.rules`, not only from the file.

For the restart case, qubesd now loads every qube's firewall at start instead of on first use. If it can't load a `firewall.xml`, it logs a warning and starts anyway. Using that qube's firewall still fails, as before.

I tested `qubes/firewall.py` and `qubes/vm/mix/net.py` from this commit, backported to 4.3.53 and installed as an RPM on Qubes OS 4.3.2 ([proof](<PROOF_URL>)). With the stock `qubes-core-dom0` 4.3.53, the net qube still applied the rule 10 minutes after expiry in the restart case. With the commit, in both cases the rule was gone from the net qube's QubesDB within 0.1 s of expiry. Eight seconds after expiry, no ping passed in either case (three in each). I didn't run main live: it is 4.4.1, and the test machine runs 4.3.2.

The new and changed unit tests fail on main and pass with the commit. The existing `test_006_auto_expire_rules` changes because its timer never ran (offline mode and `loop.time()` as the timestamp). Release 4.3 needs the fix too: the cherry-pick has two context conflicts, and the proof has the resolved backport.
