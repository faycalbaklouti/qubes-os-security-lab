1. This changes how `qubes.eclass` verifies a release on `HEAD`. It adds a check on the signed release name and labels the issue low priority security.

2. Not stated.

3. It checks the signed release name on `HEAD`. The title doesn't say what it compares the name against.

4. Not stated.

5. Can a valid signature for a different release pass the current checks? Which builds are affected? I'd check that the change rejects a mismatched release and still accepts the intended one.

6. None.

7. Yes. I'd want to see the same mismatched release accepted before the change and rejected afterward, alongside a successful normal build. The title alone doesn't establish the security impact.
