Title: Always set _closed future in StdoutWriterProtocol.connection_lost
Repository: QubesOS/qubes-app-linux-split-gpg2 (https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/24, merged 2025-06-08T03:06:41Z)

Otherwise when the stdout stream is closed wait_closed will hang forever.

Also add tests that check that the service terminates correctly.

And add a fix of #25 for Ubuntu 22.04.

QubesOS/qubes-issues#9779
