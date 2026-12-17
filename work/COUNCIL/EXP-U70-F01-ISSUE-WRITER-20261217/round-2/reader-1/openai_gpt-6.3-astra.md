1. The issue concerns memory mapping in PV dom0 on the qubes-dev kernel. A qube's ioreq page can be mapped over dom0's own RAM.

2. PV dom0 can overwrite an existing RAM mapping. The consequences for users and whether an untrusted qube can trigger this are not stated.

3. Not stated.

4. Not stated.

5. I'd ask which configurations are affected, who controls the mapping, and what evidence establishes the security impact.

6. None. I read the entire title.

7. Yes. I'd want to see the evidence for the security classification. No “Testing and verification” section is visible in the supplied text.
