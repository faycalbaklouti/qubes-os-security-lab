<!-- https://github.com/mirage/mirage-tcpip/issues/513 -->
# unix stack may raise in `listen`

The `Unix.bind` in Tcpv4v6\_socket is not guarded and may raise an exception. This leaks file descriptors, and the interface should be revised (or specified in a way that allows exceptions to occur).

Maybe a check in "connect" should be done if the IP address(es) are available at the moment (though obviously that may change during the operation of a unikernel.

Any ideas how to deal with that? Any networking unikernel were you specify `dist/my-unikernel --ipv4=<public-ip>/24` fails with an exeption (Unix.error EADDRNOTAVAIL) if `<public-ip>` is not configured on the host.
