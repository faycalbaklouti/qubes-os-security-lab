1. This is about required block devices whose backend marks them read-only. The change makes Qubes respect that setting when attaching them.

2. The title implies that Qubes ignores the backend’s read-only setting for required block devices. The consequence and who experiences it are not stated.

3. It honors the backend’s read-only mode for required block devices.

4. Not stated.

5. Does the current behavior cause attachment to fail or allow writes? What happens when the assignment explicitly requests read-write access? Do writable devices still attach normally?

6. None.

7. Yes. I’d want to see the original failure, confirmation that the attached device is read-only in the target qube, and a regression check with a writable device.
