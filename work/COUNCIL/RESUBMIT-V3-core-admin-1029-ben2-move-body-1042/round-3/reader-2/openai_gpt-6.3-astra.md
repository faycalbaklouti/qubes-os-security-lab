1. This is about detaching a qube from its previous network provider when its `netvm` property changes. The title identifies the event handler where the detachment should happen.

2. Not stated.

3. It detaches the old net qube in `property-set:netvm`.

4. Not stated.

5. What currently goes wrong when switching net qubes? I'd check that switching providers and setting `netvm` to `None` both remove the old connection without disrupting the new one.

6. None. I read the entire title.

7. Yes. I'd want to see the failure before the fix and the resulting network connections afterward. No “Testing and verification” section is visible in the supplied text.
