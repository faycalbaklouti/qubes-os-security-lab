1. This is a small performance improvement to how Qubes reads Python entry points. It aims to avoid reading the same group repeatedly.

2. The title implies repeated reads. Who is affected and when: not stated.

3. It reads each entry point group once. The scope of “once” is not stated.

4. Not stated.

5. Once per process, per application instance, or per operation? I'd check whether the change preserves plugin discovery and loading order, and how much time it saves in practice.

6. None.

7. Yes. I'd look for before-and-after timings and confirmation that the same plugins still load. No testing section is visible in the supplied text.
