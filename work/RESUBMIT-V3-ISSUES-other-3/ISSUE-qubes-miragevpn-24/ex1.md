<!-- source: https://github.com/robur-coop/qubes-miragevpn/issues/19 -->
# Tunnel issue after a while

Dear developers,
With the current head the tunnel is working fine for me, but after some times (something like around 1h when I tried), I have the following messages and the unikernel does not forward packets anymore. Looking at the logs I think this issue may be more related to miragevpn library, but this unikernel is my usecase :)
I don't have knowledge to really understand the root cause :( It seems to start with `no channel found! 0` but I don't know why this occurs.

If someone interested needs more logs I'll try to reproduce :)
Best.

```
...
[2025-07-01 15:37:05] 2025-07-01T13:37:05-00:00: [INFO] [ovpn.engine] authenticating with CA X.509 certificate
[2025-07-01 15:37:05] version 3
[2025-07-01 15:37:05] serial 36a6 eed1 5b1d 5039  XXXX 5408 f707 a448  dc8d 2112
[2025-07-01 15:37:05] algorithm ECDSA-SHA256
[2025-07-01 15:37:05] issuer /CN=cn_FD65yBFXXXX7Ix5C
[2025-07-01 15:37:05] valid from 2025-05-22 08:28:26 +00:00 until 2035-05-20 08:28:26 +00:00
[2025-07-01 15:37:05] subject /CN=cn_FD65yBFXXXX7Ix5C
[2025-07-01 15:37:05] extensions subjectKeyIdentifier 59ee 3788 1b4d 708f  XXXX 7556 8d8a 29e7  849c 0d2e
[2025-07-01 15:37:05] keyUsage CRL sign, key cert sign basicConstraints CA true depth none
[2025-07-01 15:37:05] authorityKeyIdentifier identifier 59ee 3788 1b4d 708f  XXXX 7556 8d8a 29e7  849c 0d2e
[2025-07-01 15:37:05] issuer directory /CN=cn_FD65yBFXXXX7Ix5C
...
```

The two last warnings are printed continuously which hangs the connexion.
