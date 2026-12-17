1. This changes how a qube switches network providers. It moves detachment of the previous net qube into the `property-set:netvm` handler.

2. Not stated.

3. It detaches the old net qube when the `netvm` property has been set.

4. Not stated.

5. I'd check when detachment happens relative to attachment of the new net qube, what happens if the property change fails, and whether setting `netvm` to `None` still works.

6. None. I read the whole title.

7. Yes, if available. I'd want to see the failure before the fix and a successful NetVM switch afterward. No such section is visible here.
