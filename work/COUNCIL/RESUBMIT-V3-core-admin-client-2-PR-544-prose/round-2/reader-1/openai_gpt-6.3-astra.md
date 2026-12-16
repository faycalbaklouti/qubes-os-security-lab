1. This fixes a bug in `qvm-start-daemon`. It skips GUI checks for qubes that handle only audio.

2. Audio-only qubes undergo GUI checks. What goes wrong as a result is not stated.

3. It skips GUI checks in audio-only qubes.

4. Not stated.

5. How does the daemon identify an audio-only qube? I'd check that audio still starts and that qubes handling both GUI and audio still run the GUI checks.

6. None.

7. Yes. I'd want to see the failure before the fix and confirmation that both configurations work afterward.
