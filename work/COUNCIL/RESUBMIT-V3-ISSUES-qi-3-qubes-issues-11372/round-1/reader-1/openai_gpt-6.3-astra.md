1. Preloaded disposables can start with firewall rules and tags that no longer match their template. The linked fix makes Qubes refresh waiting disposables when either changes.

2. Users who tighten their disposable template’s firewall while preloads are waiting can still launch disposables with the network access they just revoked. Untrusted code in those disposables can reach external hosts. The report also mentions stale tags but doesn’t demonstrate their impact.

3. QubesOS/qubes-core-admin#1015 adds firewall rules and tags to the comparison that determines whether a preload needs refreshing.

4. The existing check already compares preloads with their template but overlooks these two settings. Extending it lets Qubes use its existing refresh mechanism.

5. I’d check whether a disposable requested immediately after a firewall change can still receive the old rules, whether tag changes alone trigger a refresh, and whether unchanged preloads remain available.

6. I would have skimmed these sentences:
   - “R4.3 initial setup preselects them on machines with at least 15 GB of RAM ([setup](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/gui/spokes/qubes_os.py#L623), [RAM check](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/utils.py#L185-L194)).”
   - “Written with AI assistance: AI models found the bug, ran the tests on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There’s no “Testing and verification” section here. I’d open “Decisive trace lines” and the linked live run with the fix to check the results after the change, particularly for tags.
