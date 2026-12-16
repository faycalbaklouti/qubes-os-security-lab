Start a dummy qubes-graphical-session.target when qubes-session finishes
setting things up, and schedule its stop when qubes-session is stopped.
Use qubes-graphical-session.target, because graphical-session.target
cannot be started directly.

This allows starting GUI applications via systemd user services.

Fixes QubesOS/qubes-issues#9576
