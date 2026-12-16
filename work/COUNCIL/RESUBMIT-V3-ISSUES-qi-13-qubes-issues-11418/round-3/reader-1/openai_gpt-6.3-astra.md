1. Qubes OS 4.4 lets users change a running qube's template without restarting it. The Whonix and Kicksecure extensions apply the new template's policy tags immediately, even though the qube is still running the old template.

2. Users who change a running qube's template can temporarily get the wrong RPC permissions. A Whonix-Workstation can read the dom0 clock, while a Fedora qube switched to Whonix gains access to `sdwdate-gui.ConnectCheck` before reboot.

3. QubesOS/qubes-core-admin#1041 records the old template before the extensions update their tags. The review proposes delaying the tag updates in the extensions instead.

4. The extensions already consult the active template, but their handlers run before `active_template` records the old one. Recording it earlier lets them see the template actually in use. The reason to prefer the alternative is not stated.

5. I'd check that both extensions retain the correct tags until shutdown, apply the new tags on the next boot, and handle multiple template changes before reboot. I'd also ask whether changing the event ordering in core-admin affects other extensions.

6. I would have skimmed these sentences:
   - “QubesOS/qubes-core-admin-addon-whonix#31 made the extension follow the active template.”
   - “Related: #11372 covers a different path for preloaded disposables.”
   - “Written with AI assistance: AI models found this bug, ran the steps on a Qubes OS 4.4 development install and wrote this text, and nothing was checked by hand.”

7. There is no “Testing and verification” section. I'd open “Tag events during the change, and the reverse case” to check the event ordering and the reverse switch. The visible trace already establishes the forward case.
