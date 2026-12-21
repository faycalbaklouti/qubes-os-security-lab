1. A compromised stub domain can retain access to a memory page after it’s freed. This could let it access memory belonging to other qubes.

2. Other qubes lose memory isolation from the compromised stub domain. The affected configurations are not stated.

3. Not stated.

4. Not stated.

5. Which Qubes and Xen versions are affected? Was access to another qube’s memory demonstrated on a live system? Does the fix prevent stale mappings without breaking normal stub domain operation?

6. None.

7. Yes. I’d want to see whether cross-qube memory access was demonstrated, rather than inferred from the stale mapping. No testing section is visible in the supplied text.
