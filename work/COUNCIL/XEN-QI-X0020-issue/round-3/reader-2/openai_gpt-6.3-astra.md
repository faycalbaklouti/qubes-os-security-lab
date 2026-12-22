1. A qube using 32-bit PAE can cause Xen to read beyond the page containing its page table. The title flags this as a medium-priority security issue.

2. Xen reads outside the page table page when a qube uses 32-bit PAE. The consequences for users or other qubes are not stated.

3. Not stated.

4. Not stated.

5. Which Qubes configurations are affected? What was the observed consequence of the out-of-bounds read, and what evidence supports the security classification?

6. None.

7. Yes. I'd want to see evidence of the read and its impact on a running Qubes system. No such section is visible in the supplied text.
