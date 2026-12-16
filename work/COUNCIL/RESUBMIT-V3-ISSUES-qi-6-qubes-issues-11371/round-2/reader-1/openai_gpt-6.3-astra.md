1. Disposables can end up with two sets of GUI and audio tags: the system defaults and the ones inherited from their template. The linked fix updates the tags when the disposable inherits those properties.

2. Users whose disposable templates specify a non-default GUI or audio qube get stale default tags on both named and unnamed disposables. The report doesn't say what practical effect those extra tags have.

3. QubesOS/qubes-core-admin#1014 updates the tags when the template's properties are cloned, removing the stale default tags.

4. The extensions assign tags before the disposable inherits its template's settings. Cloning bypasses the property-set event that would normally remove the old tags.

5. I'd check both named and unnamed disposables, including cases where only one of the two properties differs from the default. I'd also ask whether any existing policy relies on these tags and whether already-created disposables need correction.

6. “Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open “R4.3.2 dom0, bare metal, 16 Dec 2026” to check the unnamed disposable result, since the visible reproducer creates only a named disposable.
