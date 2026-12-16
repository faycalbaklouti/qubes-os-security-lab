1. The RPM signing script trusts filenames supplied by a component’s `.buildinfo` file. It can therefore sign the checksum and size of a file outside the build directory. No security impact was demonstrated.

2. Anyone signing an RPM component with such a `.buildinfo` entry gets a successful signature covering an unintended file.

3. QubesOS/qubes-builderv2#272 rejects invalid filenames and stops signing with an error.

4. The script constructs each path from the build directory and the supplied filename. Rejecting invalid names prevents it from hashing files outside that directory.

5. I’d check which filenames the fix accepts, whether legitimate builds still sign successfully, and whether symlinks can still lead outside the build directory. The proof link is also still a placeholder.

6. “You need gpg and a signing key in `$key`.”

   “I don't know of a workaround.”

   “Written with AI assistance: AI models found the bug, ran the steps outside Qubes OS and wrote this report, with nothing checked by hand.”

7. There’s no “Testing and verification” section. I’d open “Output” to compare the signed checksum with the independently calculated checksum of the outside file.
