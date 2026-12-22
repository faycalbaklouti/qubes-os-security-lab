# Evidence for the two Xen proof pages

These pages document ordinary functional failures. They do not report a
vulnerability, add a test procedure, or send anything upstream.

The historical proof at tracker commit
`7aa9765817721365bdbc62be77855b9d8e049244` establishes the nested KVM
environment, Xen `4.23-unstable` at `fd1959f8f6f5`, GCC 13.3.0,
Ubuntu 24.04 dom0, and KSM on in the outer host and off in Xen dom0.
It credits Claude Opus 5.5 for the test execution.

- HypFS: 12,215 errors out of 400,000 stock release reads. Patched release
  and debug each recorded zero out of 400,000. Both patched runs passed
  the named HypFS commands and XTF selftests. The read was privileged.
- vchan: the stock proxy aborted on a local `EAGAIN`. The patched proxy
  survived and exited 0. A separate normal-use transfer over the real
  channel received 1,048,576 bytes per direction with matching SHA-256
  digests. The guest endpoint did not trigger the test's local socket
  condition.

The historical report attributes the original kit preparation to
Gemini 4 Carbon and Claude Opus 5.5 and kit review to Gemini 4 Carbon.
The initial finding and fix authors are not recorded. Neither case
demonstrated an effect across a privilege boundary under Xen `AGENTS.md`
§5.1 at `28bd01fa26a3`. Xen source references and the distinct live-test
results are kept separate.

The patch adds two Markdown files and four complete, already-scrubbed
result logs. Binary patch hunks preserve mixed line endings and whitespace
in the logs, not program binaries. The original serial transcripts are
not copied because they retain a test-machine name. No historical files
change. The before render shows the older combined proof because neither
standalone page existed at the base.
