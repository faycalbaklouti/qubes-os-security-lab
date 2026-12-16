Commit messages written by the maintainer (BawdyAnarchist). The maintainer commits straight to main and writes no pull request descriptions. All of their commit messages are a single line; the long ones carry the whole explanation. Each entry below is a whole message, verbatim.

ff1a077 (2026-12-12)
Add sanitization guards for values that are pulled from a running cell. This prevents any problems with a compromised cell from feeding bad values into append (eval)

5759923 (2026-12-13)
Rework THROW and WARN to THROW and MSG, with a common helper to reduce code, and generalize the MSG function for versatility.

537f652 (2026-12-14)
Modifying the TRAP. This can just be rolled into append, along with a new generic pop command. Altho the order is now reversed, so we create a special function to run the trap, which does not exit on errors like execute_commands would do.

d2f7fdf (2026-12-12)
Disallow symlinks in the chflags query
