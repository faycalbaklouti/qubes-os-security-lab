Title: Avoid ppoll timeout if there is prefix data already ready to send

If there is prefix data to send (and a space for it), do not wait for
other trigger, but go directly to sending it. Otherwise, it may end up
waiting 10s timeout if no other trigger happens. In practice, most of
the time (but not every time), vchan trigger would happen early on
connection setup anyway.

Fixes QubesOS/qubes-issues#9951
