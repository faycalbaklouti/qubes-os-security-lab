1. The Split SSH agent silently loads keys without their configured restrictions when it starts in a Fedora vault with SELinux enforcing. A client qube allowed to use the agent can then get signatures that the key owner intended to forbid.

2. Users of `qubes-split-ssh` who set per-key restrictions in an affected vault lose confirmation prompts, destination restrictions and key expiration whenever the service starts. A compromised client with agent access can use those keys without the restrictions, and `split-ssh list` gives the user no indication that they're missing.

3. QubesOS/qubes-app-linux-split-ssh#3 reads the option file directly instead of checking its readability first.

4. SELinux denies the preliminary readability check, which the script treats as a reason to load the key without options. The text doesn't explain why reading the file directly succeeds where the check fails.

5. I'd check what happens when the option file exists but genuinely cannot be read. Does the agent refuse to load that key? I'd also want to see all three restrictions enforced after a service restart and a vault boot with the proposed fix, and confirm that keys without option files still load normally.

6. I would have skimmed these sentences:

   > Policy lets the client use the agent.

   > Per-key limits restrict its use.

   > The options worked in a Debian 13 container without SELinux.

   > No Debian vault was tested.

   > Written with AI assistance: an AI found and reproduced the bug and wrote this text, but no person re-ran the steps.

7. There is no “Testing and verification” section in the rendered issue. I'd open “A client qube signing through the agent, shipped 1.1.0” because the visible reproducer shows that a key remains listed, while the security claim rests on the client actually obtaining signatures.
