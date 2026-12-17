1. This concerns how a qube switches network providers. The title says the old network provider should be detached in the `property-set:netvm` handler.

2. Not stated.

3. It detaches the old net qube in `property-set:netvm`.

4. Not stated.

5. Why does detachment belong in the post-set handler? What happens if the property change fails, the new NetVM is `None`, or the qube is running?

6. None. Only the title was visible.

7. Yes. I'd want to see the original failure and confirm that switching NetVMs still works. No “Testing and verification” section was visible.
