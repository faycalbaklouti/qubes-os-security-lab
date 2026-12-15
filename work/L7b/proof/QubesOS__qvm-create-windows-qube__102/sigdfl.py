#!/usr/bin/env python3
"""sigdfl.py <cmd...>: run cmd as the leader of a new process group with SIGINT/SIGQUIT at their defaults,
like a foreground job in a terminal (a background job started by a non-interactive shell ignores SIGINT)."""
import os, signal, sys
signal.signal(signal.SIGINT, signal.SIG_DFL)
signal.signal(signal.SIGQUIT, signal.SIG_DFL)
os.setsid()
os.execvp(sys.argv[1], sys.argv[1:])
