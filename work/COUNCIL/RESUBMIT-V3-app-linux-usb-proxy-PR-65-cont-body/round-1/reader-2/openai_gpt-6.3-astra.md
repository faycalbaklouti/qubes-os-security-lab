1. This restores the attachment cache in `q-dev`. It also fixes two problems involving the backend and rollback, though the title doesn't say what they are.

2. Not stated.

3. Restores the attachment cache and fixes backend and rollback handling.

4. Not stated.

5. Why was the cache removed? What happens when a device changes backends or an attachment fails? I'd check that the cache still matches the actual attachments in both cases.

6. None.

7. Yes. I'd want to see the original failures reproduced and confirm that ordinary attach and detach operations still work.
