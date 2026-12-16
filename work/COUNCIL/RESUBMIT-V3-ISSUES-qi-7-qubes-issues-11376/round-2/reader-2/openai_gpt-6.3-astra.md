1. A net qube continues sending DNS queries to the previous server after its DNS configuration changes. The problem affects queries sent through a socket that was already open.

2. Users whose net qube switches DNS servers may still have queries sent to the old server through an existing socket.

3. Not stated.

4. Not stated.

5. Does the problem persist until the socket closes? Do newly opened sockets use the new server immediately? I’d want a reproduction that distinguishes the two cases.

6. None.

7. Yes. I’d look for evidence showing which server receives queries from the same socket before and after the DNS change.
