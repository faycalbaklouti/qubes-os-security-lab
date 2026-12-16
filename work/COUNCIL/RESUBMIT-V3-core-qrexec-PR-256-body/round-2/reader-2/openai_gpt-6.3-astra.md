1. This fixes how the daemon tracks policy handlers. It reclaims slots when handlers are killed and logs identifiers it can't match.

2. Killed policy handlers leave slots occupied. Who is affected and what happens when slots run out are not stated.

3. The daemon frees slots for killed policy handlers and logs unmatched identifiers.

4. Not stated.

5. I'd check that the daemon frees each slot exactly once, that a late response can't affect a reused slot, and whether unmatched identifiers can flood the log.

6. None. I read the whole title.

7. Yes. I'd want to see that killing handlers no longer exhausts the available slots and that subsequent requests still succeed. No testing section was visible in the supplied text.
