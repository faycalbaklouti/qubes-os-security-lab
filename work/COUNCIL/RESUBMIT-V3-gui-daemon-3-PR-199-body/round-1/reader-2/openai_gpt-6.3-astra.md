1. This is about how `shmoverride` maps grant references when `privcmd` is unavailable. The change aims to keep those mappings working.

2. The title suggests grant mapping fails without `privcmd`. Who encounters this and what they see are not stated.

3. It keeps grant mapping working without `privcmd`. How it does so is not stated.

4. Not stated.

5. When is `privcmd` unavailable in a supported configuration? Which mapping path still works in that case? Does the change preserve existing behavior when `privcmd` is available?

6. None. Only the title was visible.

7. Yes. I'd want to see grant mapping succeed without `privcmd` and a regression check with it available. No “Testing and verification” section was visible.
