1. Named and unnamed disposables retain the system default GUI and audio tags even when their template specifies different qubes. The linked PR updates the tags when the disposable inherits the template’s properties.

2. Users who configure a non-default GUI or audio qube on a disposable template get disposables with conflicting tags. The practical effect beyond incorrect tags is not stated.

3. QubesOS/qubes-core-admin#1014 updates the tags when cloning the template’s properties so they reflect the disposable’s actual GUI and audio qubes.

4. The extensions assign the default tags during initialization. Cloning properties bypasses the event that would normally remove those tags, so the fix updates them at that point.

5. I’d check whether the fix covers unnamed disposables, templates overriding only one of the two properties, and subsequent property changes. I’d also ask whether any existing policy relies on these tags.

6. I would have skimmed these sentences:
   - “No qube needs to start.”
   - “So does the audio extension.”
   - “Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There’s no “Testing and verification” section. I’d open “Steps run on R4.3.2, 16 Dec 2026” to see whether the tests covered unnamed disposables, since the visible reproducer creates only a named one.
