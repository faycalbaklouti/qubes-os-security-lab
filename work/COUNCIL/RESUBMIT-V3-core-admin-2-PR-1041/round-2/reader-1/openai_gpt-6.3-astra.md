1. Changing a running qube’s template can give it the new template’s qrexec permissions while it still runs the old system. This PR records which template is actually running before the Whonix and Kicksecure extensions update the qube’s tags.

2. Administrators who switch a running qube to or from a Whonix or Kicksecure template can unintentionally change its permissions before restart. A Whonix-Workstation switched to Fedora could immediately read dom0’s clock. Qubes OS 4.3 is unaffected.

3. It moves the assignment of `active_template` from `property-set:template` to `property-pre-set:template`.

4. The extensions currently run before the qube class records the old template. Recording it earlier makes the running template available to every change handler and follows the existing deferred netvm pattern.

5. What happens if a later `pre-set` handler rejects the change? I’d check whether the leftover `active_template` affects subsequent template changes or shutdown. I’d also check repeated switches while running, both directions of the switch, and whether the correct tags take effect at the next start.

6. “Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.4.1 (development) in a virtual machine and in a container, with no check by hand.”

7. Yes. I’d want to see that the running Whonix-Workstation still gets denied after the switch, that Fedora gets access after restart, and whether the rejected-change case was tested.
