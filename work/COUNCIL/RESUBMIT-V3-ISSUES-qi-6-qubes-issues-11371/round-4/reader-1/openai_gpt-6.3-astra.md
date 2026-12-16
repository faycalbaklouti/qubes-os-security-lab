1. Disposables inherit the correct GUI and audio qubes from their template but retain tags for the system defaults. The linked PR corrects the tags during creation.

2. Users whose disposable template overrides the default GUI or audio qube get conflicting tags on both named and unnamed disposables. The text doesn't say what happens to users as a result of those extra tags.

3. QubesOS/qubes-core-admin#1014 updates the GUI and audio tags when the disposable inherits the template's properties.

4. Cloning properties skips the property-set event that normally removes the old tag, so the tags need updating during cloning.

5. I'd check whether the fix covers unnamed disposables and templates that override only one of the two properties. I'd also ask whether any policy relies on the stale tags.

6. “Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open “Steps run on R4.3.2, 16 Dec 2026” to check the unnamed disposable case, since the visible reproducer creates only a named disposable.
