When a qube closes its playback vchan, `pacat-simple-vchan` in dom0 drains and frees the playback stream. It reads commands from the record vchan until the audio server connection closes. A CORK or UNCORK in that window makes the daemon pass a NULL stream to libpulse, which aborts the daemon with a core dump.

Without a playback stream, the daemon skips the libpulse call and saves the requested state in `u->play_corked`, as it does before the stream connects. Commit c6ce403 added a similar check for the record stream.

 The daemon leaks the `pa_operation` returned by each successful `pa_stream_cork()` call. A qube can keep increasing dom0 memory use by sending UNCORK repeatedly. All six callers now use a helper that drops the operation immediately, as `pa_stream_drain()` callers do. The helper checks for NULL, which `pa_stream_cork()` returns when the stream isn't ready.

The daemon still logs every command in a flood.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 on real hardware, with nothing checked by hand.
