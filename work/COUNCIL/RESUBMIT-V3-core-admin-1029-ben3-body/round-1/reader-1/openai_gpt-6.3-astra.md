1. This is about changing a qube's NetVM. The proposed fix moves detachment of the previous NetVM into the `property-set:netvm` handler.

2. Not stated.

3. It detaches the old network provider when the `netvm` property is set.

4. Not stated.

5. What goes wrong with the current event ordering? I'd check that changing or clearing the NetVM of a running qube removes the old connection and that a failed property change leaves the existing connection intact.

6. None.

7. Yes. I'd want to see the failure before the fix and how the connection behaves afterward. No "Testing and verification" section is visible in the supplied text.
