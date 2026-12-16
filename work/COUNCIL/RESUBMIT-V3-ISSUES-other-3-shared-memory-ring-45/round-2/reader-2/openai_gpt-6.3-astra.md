1. A peer can supply a producer index that falls outside the ring's valid range. This causes qubes-mirage-firewall to crash.

2. The firewall crashes when it encounters an invalid producer index from its peer. Which users or configurations are affected is not stated.

3. Not stated.

4. Not stated.

5. I'd ask how the crash was reproduced, what the firewall should do with an invalid index, and whether the fix handles normal index wraparound correctly.

6. None. I read the entire title.

7. Yes. I'd want to see the crash reproduced and the same case handled safely after the fix. No testing section is visible here.
