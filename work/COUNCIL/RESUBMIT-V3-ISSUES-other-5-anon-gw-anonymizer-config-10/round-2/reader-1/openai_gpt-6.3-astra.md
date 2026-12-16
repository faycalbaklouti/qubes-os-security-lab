1. The default onion-grater profile still uses `exe-paths`, which onion-grater no longer reads. It lacks the AppArmor setting needed to match local clients on Whonix-Gateway.

2. Clients connecting over loopback cannot get access through the default profile. This is inferred from the code. Whonix-Workstation clients and the default Qubes-Whonix setup are unaffected.

3. PR #11 adds `apparmor-profiles` to the default filter.

4. The current matcher checks the AppArmor profile and user for local clients. Without `apparmor-profiles`, the filter cannot match them.

5. Which supported setup has real loopback clients? Why did both builds close their connections? I'd want to see an intended client succeed after the fix and an unauthorized client remain denied. I'd also check which AppArmor profiles #11 allows.

6. “This follows from the code.”

   “Written with AI assistance: the AI found the problem, tested it on Qubes-Whonix and wrote this text, with no manual rerun.”

7. There is no “Testing and verification” section. I'd open “Generated profile, current package vs #11” to check the exact configuration change, though it wouldn't resolve the unanswered question about live client access.
