I think this is not the right target, and is poorly worded.

The real issue is WHY qvm-clone duplicates the IP address when that has
been manually set ("static IP" is just wrong - all qubes with netvm
set have static IP addresses).
qvm-clone on a qube with the default IP does not generate a clone with
the same IP.

When the ability to manually set IP address was introduced it was stated
that the IP could not be duplicated. This requirement is no longer
honored. Indeed, qvm-prefs IP allows multiple qubes with the same IP.

This is the root cause of this issue and should be addressed.
