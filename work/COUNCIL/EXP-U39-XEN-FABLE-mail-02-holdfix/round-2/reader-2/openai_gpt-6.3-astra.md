1. Enabling MSI in one guest leaves the next guest unable to use MSI-X. The subject classifies this as a low-priority security bug in Xen’s x86 MSI handling.

2. The next guest loses MSI-X. The subject doesn’t say which devices or configurations are affected.

3. Not stated.

4. Not stated.

5. Does this require assigning the same physical device to both guests in succession? What is the observable impact on the second guest? What fix is proposed, and how was it tested?

6. None. Only the subject is visible.

7. Yes. I’d want to see evidence of the second guest losing MSI-X and recovering with the fix. No testing section is visible.
