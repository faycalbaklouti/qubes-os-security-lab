1. A compromised stubdomain can retain access to a memory page after it’s freed. If another qube gets that page, the stubdomain can access memory belonging to that qube.

2. Memory isolation breaks for other qubes whose memory remains accessible to the compromised stubdomain. Which configurations are affected is not stated.

3. Not stated.

4. Not stated.

5. Which Qubes OS and Xen versions are affected? Was access to another qube’s memory demonstrated on a live system? Does the proposed fix prevent stale mappings without breaking normal device emulation?

6. None. I read the entire title.

7. Yes. I’d want to see evidence of cross-qube memory access, rather than just a mapping that survives page release. No testing section is visible in the supplied text.
