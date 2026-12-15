#!/usr/bin/python3
# SSH_AGENTC_REQUEST_IDENTITIES (len 1, type 11) on stdout; reads the reply from stdin of the caller.
import sys, struct
sys.stdout.buffer.write(struct.pack('!IB', 1, 11)); sys.stdout.buffer.flush()
