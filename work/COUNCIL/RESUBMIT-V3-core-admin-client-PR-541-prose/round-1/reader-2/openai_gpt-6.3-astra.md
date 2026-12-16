1. This is a performance change to how the client caches VM power states. It uses the information returned by `admin.vm.List` to populate empty caches.

2. Not stated.

3. It fills empty power state caches from `admin.vm.List`.

4. Not stated.

5. I'd check whether this saves separate power state queries, whether existing cached states are preserved, and whether subsequent power state changes still invalidate or update the cache correctly.

6. None. I read the whole title.

7. Yes. I'd want to see how many queries this saves and whether cached states stay accurate when a VM starts or stops. No testing section was visible in the supplied text.
