Otherwise when the stdout stream is closed wait_closed will hang forever.

Also add tests that check that the service terminates correctly.

And add a fix of #25 for Ubuntu 22.04.

QubesOS/qubes-issues#9779
