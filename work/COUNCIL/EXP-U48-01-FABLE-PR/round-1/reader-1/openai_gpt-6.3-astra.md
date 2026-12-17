1. This is about how fwupd handles metadata downloads on Qubes. It makes a PKCS#7 signature mandatory.

2. The title implies that unsigned metadata can currently be accepted. Who is affected and what happens as a result are not stated.

3. It requires a PKCS#7 signature on downloaded metadata.

4. Not stated.

5. Does fwupd verify the signature against a trusted key, or just check that a signature exists? Will existing Qubes remotes still work?

6. None. I read the entire title.

7. Yes. I'd want to see that unsigned metadata and invalid signatures are rejected, and that a normal metadata refresh still succeeds.
