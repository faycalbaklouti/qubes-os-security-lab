1. The split-ssh agent loads keys without their configured restrictions when it starts in a Fedora-based vault with SELinux enforcing. An authorized client qube can then use keys that should have expired, required confirmation or been limited to specific destinations.

2. Users who rely on those restrictions lose them whenever the agent service starts, including at boot. `split-ssh list` doesn't tell them the restrictions are missing.

3. The linked PR replaces the option file readability test with a direct read.

4. SELinux denies the readability test, which the script interprets as a reason to load the key without options. The text doesn't explain why SELinux permits the direct read.

5. I'd check that the direct read works under the same SELinux policy, that all three restrictions hold after a service restart, and that a genuinely unreadable option file doesn't result in an unrestricted key. Keys without an option file should still load normally.

6. I would have skimmed these sentences:

   > Debian templates have no SELinux, so Debian-based vaults probably aren't affected.

   > Only a Debian 13 container was checked.

   > Written with AI assistance: an AI found and reproduced the bug and wrote this text, but no person re-ran the steps.

7. There is no “Testing and verification” section. I'd open “A client qube signing through the agent, shipped 1.1.0” to check the evidence that the client could actually sign with the restricted keys. The visible reproducer demonstrates only the expiration failure.
