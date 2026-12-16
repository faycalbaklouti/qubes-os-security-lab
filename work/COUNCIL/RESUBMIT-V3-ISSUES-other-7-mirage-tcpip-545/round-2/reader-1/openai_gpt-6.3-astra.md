1. The IPv6 stack raises `Invalid_argument` instead of dropping certain malformed packets. A harness reproduces the exception in `Ndpv6.handle`, and the report traces how it reaches the network driver.

2. IPv6-enabled unikernels can receive packets that cause their receive callback to raise. On mirage-net-xen 2.1.9, the driver probably logs an error for each packet. The report doesn't establish what happens on other drivers or demonstrate a unikernel crash.

3. Not stated. This is a bug report. The expected behavior is to drop malformed packets.

4. Not stated.

5. I'd check whether all six cases reach `Ndpv6.handle` through `Ipv6.input` and whether the driver behaves as predicted. For a fix, I'd want regression tests covering each case and valid packets of the same kinds.

6. I would have skimmed these sentences:
   - “I know of no workaround in mirage-tcpip itself.”
   - “Written with AI assistance: AI models found the bug, wrote and ran the harness and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open “Harness output on main” to see which exception each case raises and confirm the valid echo request succeeds.
