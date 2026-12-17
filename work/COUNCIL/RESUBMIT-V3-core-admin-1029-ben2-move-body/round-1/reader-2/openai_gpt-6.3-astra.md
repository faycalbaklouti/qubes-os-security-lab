1. This changes how a qube disconnects from its previous network provider when its `netvm` property changes. The detachment happens in the `property-set:netvm` event handler.

2. Not stated.

3. It moves detachment of the old net qube into `property-set:netvm`.

4. Not stated.

5. What breaks with the current event ordering? Does the old connection stay intact if setting the new NetVM fails? Does switching a running qube to another NetVM or to `None` still work?

6. None. I read the whole title.

7. Yes. I'd look for a reproduction of the bug and evidence that changing or removing a running qube's NetVM still works.
