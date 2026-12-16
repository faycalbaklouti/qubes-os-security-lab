1. This changes how `qrexec-client-vm` handles vchan buffer sizes. It uses the default buffers as a fallback, but the title doesn't say when.

2. Not stated.

3. `qrexec-client-vm` falls back to the default vchan buffers.

4. Not stated.

5. What triggers the fallback? What happens to the caller today? I'd check that the fallback preserves normal operation and doesn't mask unrelated errors.

6. None. Only the title was visible.

7. Yes, if available. I'd want to see the original failure and whether the same operation succeeds with the default buffers. No testing section was visible.
