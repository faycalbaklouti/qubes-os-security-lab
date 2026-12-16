1. Leftover sudoers rules allow `user` to read the entire boot journal. The title classifies this as a low-priority bug.

2. `user` can read the full boot journal. Which installations are affected and what access `user` should have are not stated.

3. Not stated.

4. Not stated.

5. Which sudoers rules grant access, why are they still present, and does removing them break any legitimate systemcheck operation?

6. None.

7. Yes. I'd want to see that `user` loses unintended journal access while systemcheck still works. No testing section is visible here.
