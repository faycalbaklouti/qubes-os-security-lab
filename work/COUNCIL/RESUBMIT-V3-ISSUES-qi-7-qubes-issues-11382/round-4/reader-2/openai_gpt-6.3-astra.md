1. Anti Evil Maid mounts its USB stick over `/usr/lib` when the stick has a particular label. The label contains `..` path components that appear to take the mount outside its intended directory.

2. Users of Anti Evil Maid with a USB stick labeled `aem/../../../lib` lose access to the original contents of `/usr/lib` while the stick is mounted there.

3. Not stated.

4. Not stated.

5. Who controls the USB label? Which system's `/usr/lib` gets covered, and what happens during boot? Does the proposed fix preserve support for legitimate labels?

6. None.

7. Yes. I'd want to see the actual mount point before and after the fix, plus a successful boot with a normally labeled stick. No testing section is visible in the supplied title.
