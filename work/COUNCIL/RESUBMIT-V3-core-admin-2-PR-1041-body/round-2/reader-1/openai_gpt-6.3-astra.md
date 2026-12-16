1. A running qube can get the policy permissions of its next template while it still runs the old one. This PR fixes the order in which Qubes records a deferred template change and updates the qube's tags.

2. On Qubes OS 4.4.1 (development), switching a running Whonix-Workstation to Fedora immediately lets it read the dom0 clock, which Whonix policy forbids. The tag mismatch also affects Kicksecure and changes in the opposite direction. Qubes OS 4.3 is unaffected.

3. It records the old template as `active_template` in `property-pre-set:template`, before the extensions update their tags. The tags then follow the new template at shutdown.

4. The current handlers run in the wrong order. Recording the active template earlier gives every handler the same view of what's running and follows the existing pattern for deferred NetVM changes.

5. I'd check what happens if a later pre-set handler rejects the change, whether switching templates several times before shutdown preserves the original active template, and whether leaving `gui-events-max-delay` unset after switching back is intentional.

6. I would have skimmed these sentences:

   > I installed `qubes-core-dom0` built from `main` with and without this commit.

   > Without this commit, the call above succeeds right after the template change.

   > The two updated unit tests fail on `main` and pass with this commit, and lint passes.

   > Written with AI assistance: AI models found the bug, wrote the patch, tests and this text, and ran them in a Qubes OS 4.4.1 virtual machine and a container, with no check by hand.

7. There is no collapsed “Testing and verification” section in the rendered text. Its contents appear to be visible already. If it were collapsed, I'd open it to check the policy decision before and after shutdown and see what the Kicksecure test actually covered.
