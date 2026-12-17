1. The Qubes integration in fwupd will require a PKCS#7 signature on downloaded metadata. The title classifies this as a low-priority security fix.

2. Not stated. The title implies that unsigned metadata may currently be accepted, but it doesn't say who is affected or what the consequences are.

3. It makes a PKCS#7 signature mandatory for downloaded metadata.

4. Not stated.

5. Does the change require a valid signature from a trusted signer, or just the presence of a signature? Do existing supported remotes still work?

6. None. I read the entire title.

7. Yes. I'd want to see unsigned and invalidly signed metadata rejected and a normal signed update succeed. No testing section is visible in the supplied text.
