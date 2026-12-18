1. This is an index of 10 tested patches from an audit of 14 repositories. It highlights two problems in the optional Mirage firewall, tracks the upstream fixes, and links to nine other patches that haven't been submitted upstream.

2. Users of the Mirage firewall can have a DNS-only rule that lets a client qube reach any address and port using the specified protocol. The firewall also forwards traffic between client qubes. Split Git users can see unverified tags and have revoked or expired keys accepted. Users of `qubes-tunnel` can lose VPN connectivity because its firewall hooks don't work with `nftables`.

3. The patches address those firewall, signature verification and VPN problems, along with seven smaller package bugs. The README lists the affected behavior, test coverage and upstream status. It doesn't explain how each patch implements its fix.

4. Not stated. The text says the audit closed its own Mirage PR in favour of #243 and #244, but doesn't explain why those implementations were preferred.

5. Does #244 address traffic between clients? Does the linked Mirage patch match the upstream changes that passed the live tests? I'd also check whether the tunnel failure affects both Qubes 4.2 and 4.3, since the introduction names both but the table names only 4.3.

6. I would have skimmed these sentences:

   - “The other seven are smaller contrib fixes.”
   - “Advisory 57 tracks these and related Mirage issues.”
   - “Both model families reported `10/10 PASS` in the final review.”
   - “Three more repositories were `CLEAN`: `qubes-rofi`, `qubes-polybar` and `qubes-contrib-configs`.”
   - “Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand.”

7. There is no collapsed “Testing and verification” section. “How they were tested” is already visible. I'd open the linked Mirage proof to check which changes were tested on live Qubes and whether both firewall problems were covered.
