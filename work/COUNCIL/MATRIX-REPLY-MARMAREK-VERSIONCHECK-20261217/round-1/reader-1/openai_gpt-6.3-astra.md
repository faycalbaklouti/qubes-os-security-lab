1. The reply confirms plans for an openQA job that compares installed Qubes component versions across dom0 and every template in a test run. It will report which packages are behind and where.

2. Packages can differ in version across templates. Who is affected and what breaks as a result are not stated.

3. The job compares installed versions and lists lagging packages when the check fails.

4. Not stated.

5. How will the job distinguish an unintended version mismatch from a legitimate difference between distributions? What happens when a component is installed in only some templates?

6. “We'll link the PR here when it's ready.”

7. No. There is no “Testing and verification” section. This is a commitment to submit a PR, so I'd look for test results there.
