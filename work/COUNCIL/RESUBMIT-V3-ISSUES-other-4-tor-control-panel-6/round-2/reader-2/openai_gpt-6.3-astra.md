1. `tcp-write-torrc` saves a Tor configuration even when validation fails. It reports success to the caller.

2. Users and programs relying on the exit status can mistake an invalid configuration for a valid one.

3. Not stated.

4. Not stated.

5. Does a failed validation leave the previous configuration intact and return a nonzero exit status? Can users still save valid configurations normally?

6. None. I read the entire title.

7. Yes. I'd want to see the saved file and exit status for both valid and invalid configurations. No testing section is visible here.
