# QubesOS/qubes-core-agent-linux#703

Large feature PR with reviewer threads; kept design summary and existing details fold untouched. Removed 'Not tested with QUIC or WireGuard' and added an end-to-end section: WireGuard handshake + 5/5 pings and 200/200 DNS verbatim. Backport note: crate identical, Makefile adapted, README differs. Untested: Debian packages, QUIC, real upstream DNS. One new fold (full run with all steps); the #997 run belongs to #997. 2 folds total.
