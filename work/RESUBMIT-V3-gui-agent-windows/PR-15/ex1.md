# PR #14 by marmarek (merged): Hardcode specific supported protocol version

Rebuilding with newer headers should not automatically declare newer
version as supported, since some parts of the GUI agent may need to be
adjusted to really support it. For example version 1.7 added
MSG_WINDOW_DUMP_ACK which isn't handled by the agent (logs a warning),
or 1.8 changed clipboard size limits.

This reverts part of f7b66d1 "Send proper protocol version".

