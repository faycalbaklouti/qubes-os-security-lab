1. Preloaded disposables can retain network access after the user revokes it on their template. They also retain old tags because Qubes doesn't check either setting when deciding whether a preload is outdated.

2. Users with preloading enabled can launch a disposable expecting the new firewall rules to apply, while untrusted code inside it can still reach the network. In the reported test, both waiting disposables reached an external host despite a `drop` rule. The third request was blocked.

3. QubesOS/qubes-core-admin#1015 checks firewall rules and tags and refreshes waiting preloads when either changes on the template.

4. Qubes already checks whether a preload is outdated. Including the two missing settings in that check lets it refresh stale preloads through the existing mechanism.

5. Can a user still receive a stale preload while the refresh is underway? I'd also check that changing tags alone triggers a refresh, that unchanged preloads remain available, and that the fix works on current `main`.

6. I'd skim these sentences:
   - “R4.3 initial setup preselects them on machines with at least 15 GB of RAM ([setup](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/gui/spokes/qubes_os.py#L623), [RAM check](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/utils.py#L185-L194)).”
   - “Restoring it too soon doesn't help.”
   - “Written with AI assistance: AI models found the bug, ran the tests on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section in the rendered issue. I'd open the linked live run with the fix to see whether it covers both firewall and tag changes. The visible reproduction already makes the original firewall failure clear.
