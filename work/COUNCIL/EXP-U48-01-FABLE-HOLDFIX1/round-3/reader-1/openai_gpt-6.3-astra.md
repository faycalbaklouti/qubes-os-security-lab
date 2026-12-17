1. This concerns how fwupd handles downloaded metadata on Qubes OS. It proposes making a PKCS#7 signature mandatory.

2. The title implies that unsigned metadata can currently be accepted. The consequences and affected users are not stated.

3. It requires a PKCS#7 signature on downloaded metadata.

4. Not stated.

5. Does the change verify the signature against a trusted key or merely require its presence? Are all supported Qubes metadata sources compatible with this requirement? What justifies the security classification?

6. None. The title is short enough to read in full.

7. Yes. I’d want to see that unsigned metadata and invalid signatures are rejected, and that legitimate signed metadata still works.
