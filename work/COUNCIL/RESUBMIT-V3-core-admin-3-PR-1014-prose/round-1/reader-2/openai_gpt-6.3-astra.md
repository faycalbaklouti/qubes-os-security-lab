1. Cloning qube properties can leave the `guivm` and `audiovm` tags out of sync. The proposed fix updates both tags after cloning.

2. The tags can disagree with the cloned properties. Who is affected and what security consequence follows are not stated.

3. It synchronizes the `guivm` and `audiovm` tags after cloning properties.

4. Not stated.

5. Which tags are wrong after cloning, and what access does that grant or deny? I'd check that cloning removes stale tags, sets the correct ones, and handles inherited property values.

6. None.

7. Yes. I'd want to see the tags before and after cloning and evidence of the security impact behind `[sec:low]`.
