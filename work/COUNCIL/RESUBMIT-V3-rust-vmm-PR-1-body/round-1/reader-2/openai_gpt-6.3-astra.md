1. This fixes crashes in `vm-memory` when accessing Xen grant memory lazily. The title doesn't explain what causes the crashes.

2. Accessing Xen grant memory lazily can cause a crash. Who is affected is not stated.

3. It fixes those crashes. How it does so is not stated.

4. Not stated.

5. What triggers the crash? Does the fix preserve lazy mapping and leave eager mapping unaffected?

6. None. I read the entire title.

7. Yes. I'd want to see the crash reproduced before the fix and the same memory access succeed afterward. No testing section is visible in the supplied text.
