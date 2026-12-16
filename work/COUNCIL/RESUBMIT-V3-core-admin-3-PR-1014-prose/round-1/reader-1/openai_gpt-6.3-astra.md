1. A new disposable can retain the system default GUI or audio qube's policy tag after inheriting different settings from its template. That can give a compromised default GUI qube access to disposables it shouldn't manage.

2. Users who opt into a separate default GUI qube are affected even when a disposable's template uses dom0's GUI or no GUI qube. The default GUI qube could successfully call `admin.vm.List` on that disposable. The same stale tag problem affects audio, but the text doesn't demonstrate an audio policy violation.

3. Both extensions update their tags on `clone-properties` using their existing setters. The audio extension skips the QubesDB update because the disposable isn't running yet.

4. The extensions initially set the tags before the disposable inherits its template's properties. Cloning doesn't fire `property-set`, so `clone-properties` is the opportunity to bring the tags back into sync.

5. I'd check that both extensions remove the old tag when the inherited property is `None`, install the correct tag when the provider changes, and preserve legitimate access when it doesn't. I'd also check whether other callers of `clone_properties()` can operate on running qubes.

6. I would have skimmed these sentences:

   > A new disposable keeps the default's `guivm-*` or `audiovm-*` tag even when its template uses another GUI or audio qube, or none.

   > Policy rules for that tag still match.

   > Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on a nested Qubes OS 4.3.2 system and in a container, with no check by hand.

7. Yes. I'd want to see how closely the test grant matches the shipped policy, whether legitimate GUI access still works, and what coverage the audio change received.
