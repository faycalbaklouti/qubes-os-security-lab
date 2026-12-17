1. This changes how a qube disconnects from its old net qube when its `netvm` property changes. The title identifies the event handler where that should happen.

2. Not stated.

3. It detaches the old net qube in `property-set:netvm`.

4. Not stated.

5. Why does the detach need to happen in `property-set`? What happens if the property change fails, or if the new value is `None`? I'd check that switching between two running net qubes still works.

6. None. There's only a title.

7. Yes. I'd want to see the failure before the fix and the result afterward. No testing section is visible in the supplied text.
