1. The issue concerns which files qubes-builderv2 signs checksums for. It can sign checksums for files outside the build directory.

2. The builder signs checksums for files outside the build directory. Who is affected is not stated.

3. Not stated.

4. Not stated.

5. How do files outside the build directory get included? Are any such files intentionally included? What prevents unintended files from being signed after the fix?

6. None.

7. Yes, if available. I'd want to see that the fix excludes unintended files while still signing all expected build outputs. No such section is visible here.
