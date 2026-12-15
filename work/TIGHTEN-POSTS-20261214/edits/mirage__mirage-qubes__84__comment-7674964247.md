I cut this PR down to four small commits (`read_line`, raw clipboard decoding, 64-byte QubesDB paths, and one `size < 0` check in `Msg_chan.recv`), and asked about the size caps, `start_connection` errors and dom0-message checks in #85. Retested over real vchan on bare-metal Qubes OS 4.3.2; the results are in the description.

Written with AI assistance.
