1. This changes how Qubes handles a change of NetVM. The old network connection is detached in the `property-set:netvm` event handler.

2. Not stated.

3. It detaches the old net qube in `property-set:netvm`.

4. Not stated.

5. Why does detachment need to happen after the property changes? What happens if detachment fails, or if the new NetVM is `None`?

6. None.

7. Yes. I’d want to see the failure before the change and confirm that switching NetVMs and disconnecting a running qube both work afterward. No testing section was visible in the supplied text.
