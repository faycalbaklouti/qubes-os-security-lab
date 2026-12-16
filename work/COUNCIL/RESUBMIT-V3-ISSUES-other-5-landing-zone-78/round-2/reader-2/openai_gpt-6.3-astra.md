1. The landing zone hashes bytes from the stack instead of the Multiboot2 information. PCR 18 therefore reflects the wrong data.

2. The measurement is wrong for boots that use Multiboot2. The effect on users is not stated.

3. Not stated.

4. Not stated.

5. I'd check which bytes the landing zone passes to the hash function and whether the resulting PCR 18 value matches an independently calculated measurement.

6. None.

7. Yes. I'd want to see the expected and actual measurements before and after the fix. No testing section is visible here.
