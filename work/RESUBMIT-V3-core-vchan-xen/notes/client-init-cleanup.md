# libvchan_client_init() leaks ctrl when the connection fails (tracker note, not submitted)

Found by the round-4 shape critic (openai/gpt-6.3-astra) on #49 and checked by reading main
866285a (anthropic/claude-opus-5-5). Non-security, found by code analysis only, so it stays in
the tracker.

`libvchan_client_init_async_finish()` (vchan/init.c, `err:` label, main line 246) returns -1
without freeing `ctrl` or closing its xenstore handle. `libvchan_client_init()` then returns
NULL under the comment "error, ctrl already cleaned up", which isn't true. The path is taken
when the server domain is found dead while waiting ("domain dead") or when
`libxenvchan_client_init()` fails. Effect: one small leak (the struct, `xs_path`, the
xenstore connection, and the libxenctrl handle where it is open) per failed synchronous
connect. Callers such as qrexec-client-vm usually exit after that, so users are unlikely to
notice it. Not reproduced at run time, and no patch written.
