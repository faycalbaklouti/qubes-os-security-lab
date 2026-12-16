1. Disposables can retain the system default GUI and audio tags even when their template assigns different qubes. The stale GUI tag lets the system default GUI qube read metadata about a disposable it doesn't manage.

2. Users who opt into a separate default GUI qube and use disposable templates that override it are affected. If compromised, that GUI qube can read the disposable's class, state and UUID through `admin.vm.List` under the shipped policy. The issue demonstrates stale audio tags too, but no audio-related information disclosure.

3. QubesOS/qubes-core-admin#1014 updates the tags when the GUI and audio properties are cloned, leaving only the tags for the assigned qubes.

4. Cloning skips the property-set event that normally removes the old tag. Updating the tags during cloning addresses the cause and keeps the existing policy usable.

5. I'd check that named and unnamed disposables both get the correct tags, that overriding just one property works, and that the assigned GUI qube retains its intended access. I'd also check whether any shipped audio policy grants access through the stale audio tag.

6. I would have skimmed these sentences:

   > Tested on R4.3.2 with an ordinary qube in that role and only that rule.

   > On R4.3.2 dom0, the test used packages built from `main` with and without the PR.

   > Written with AI assistance: AI models found the bug, ran the steps and the policy test on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.

7. Yes. The fold is called “Runs on R4.3.2,” rather than “Testing and verification.” I'd open it because the numbered steps demonstrate the stale tags with dom0 as the default, whereas the security claim relies on the reverse configuration. I'd want to see the successful metadata query before the fix and its refusal afterward.
