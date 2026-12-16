Qube Manager crashed when a worker thread finished while a message box was open, because the thread object was deleted. This change keeps a reference to the thread until the dialog closes, so the window stays usable.

<details><summary><strong>Testing and verification</strong></summary>

On Qubes OS 4.3.2, before the change, closing the dialog late crashed Qube Manager; after it, the dialog closed normally. I didn't test other window managers. Proof: https://example.invalid/proof
</details>

Written with AI assistance: AI models wrote the patch and this text, and I ran the tests by hand on Qubes OS 4.3.2 (the proof page lists the model for each step).
