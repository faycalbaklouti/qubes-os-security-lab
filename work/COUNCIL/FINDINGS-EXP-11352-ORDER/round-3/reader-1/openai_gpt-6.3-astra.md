1. This is an audit of whether Qubes OS 4.3.2 enforces firewall rules during startup, shutdown and changes of net qube. Normal startup and shutdown passed the tests, but a net qube can briefly enforce outdated rules when an address is reused. The audit also documents a separate qube startup failure and retracts an earlier claim about firewall service failures.

2. Users who tighten firewall rules while a qube is halted or elsewhere, or create a qube that inherits an old address, can have traffic escape their restrictions for several seconds. Separately, starting a qube while its net qube shuts down can fail with an unexplained empty response from qubesd.

3. The change adds an advisory, audit results and evidence for the startup failure. It describes a proposed upstream fix that replaces obsolete rules with a drop-all policy and gives users a workaround. The proposed fix prevented leaks in four tested cases but failed in a fifth.

4. qubesd is the sole writer of these rules, so it can replace them when a qube disconnects. This avoids leaving permissive rules behind while preserving rules needed by another running qube with the same address. A busy firewall service can still delay enforcement.

5. I would check three things before merging:

   - Why is a demonstrated breach of a documented firewall protection classified under `outside-threat-model-worth-fixing`?
   - Does the workaround cover the remaining failure when the firewall service stays busy? The advisory recommends it generally but acknowledges that this case wasn't tested.
   - Does the verification command distinguish the rules published in QubesDB from the rules actually enforced by nftables? The remaining failure makes that distinction important.

6. I would have skimmed these sentences because they repeat earlier information or describe the audit process rather than its results:

   - “The precondition is a running net qube that holds older rules for the address.”
   - “The finding breaks a documented protection, but only for seconds, and only after the net qube held less strict rules for the same address.”
   - “Where the two passes disagree, the independent verification pass takes precedence.”
   - “Both recounts of the 77 runs matched the proof page.”
   - “The repeats and their counts aren't in this tracker.”
   - “KSM (kernel samepage merging) was off, though no result here depends on timing or memory.”
   - “The links point at qubes-core-admin v4.3.53, the version in Qubes OS 4.3.2.”

7. There is no collapsed “Testing and verification” section in the supplied text. I would open the linked proof of the firewall fix, particularly to compare the four successful cases with the remaining failure and check the limits of the workaround.
