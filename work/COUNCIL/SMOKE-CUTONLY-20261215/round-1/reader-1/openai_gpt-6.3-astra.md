1. Qube Manager can crash if a background task finishes while a message box is open. The fix keeps the worker thread object alive until the user closes the dialog.

2. Qube Manager crashes for users who have a message box open when a worker thread finishes.

3. It keeps a reference to the thread until the dialog closes.

4. Deleting the thread object while the dialog was open caused the crash. Keeping the reference prevents that premature deletion.

5. Which operation triggers the crash? I'd check that the thread object is released after the dialog closes and that repeated operations don't leave finished threads around.

6. “Written with AI assistance: AI models wrote the patch and this text, and I ran the tests by hand on Qubes OS 4.3.2 (the proof page lists the model for each step).”

7. Yes. I'd want to see how the timing was reproduced and whether the same sequence leaves Qube Manager responsive after the fix.
