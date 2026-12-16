1. The notification agent crashes when dom0 can't forward a notification. The fix reports the failure to the sending application and keeps the agent running.

2. A rejected notification, such as one with the category `x-gnome.music`, causes the agent to exit. Applications in the affected qube lose pending notifications and can't send new ones until systemd restarts the agent.

3. Handle `UnknownError` like `DBusError`, returning `org.freedesktop.DBus.Error.Failed: failed` to the application instead of exiting.

4. `UnknownError` carries no explanation to pass on to the application. The server logs the reason, and the agent already has a path for returning D-Bus errors.

5. I'd check that only the rejected request fails, that pending notifications still complete, and that a subsequent valid notification succeeds without an agent restart.

6. “Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in containers, with nothing checked by hand.”

7. Yes. I'd want to see whether the live test covered pending notifications as well as the rejected request and a subsequent successful notification.
