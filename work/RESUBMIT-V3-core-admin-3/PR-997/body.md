With the UDP forwarding service from QubesOS/qubes-core-agent-linux#703 installed, a wildcard allow in a policy file numbered above 90 lets one qube reach another qube's UDP ports. 90-default.policy explicitly denies qubes.ConnectTCP between qubes but has no such rule for qubes.ConnectUDP. qrexec already refuses calls that match no rule.

The new qubes.ConnectUDP block follows qubes.ConnectTCP and mirrors its deny rule, one-line warning and example. Administrators must put rules for the service in a policy file numbered below 90, as for qubes.ConnectTCP. Later allow or ask rules no longer match the service between qubes.

<details><summary><strong>Testing and verification</strong></summary>

I tested it on bare-metal Qubes OS 4.3.2 with qubes-core-dom0 4.3.53 rebuilt with the same four lines, and the guest packages of #703 in the test qubes. A late wildcard allow was answered with the signed 4.3.53 package, refused with the rebuilt one and answered again with the signed package reinstalled. The rule from the new example, in a file numbered below 90, was answered in all three runs, and so was `qvm-connect-tcp`. The policy decision depends only on the service name, which #703's current head still uses, and qrexec's own policy parser gives the same three answers. The repository has no unit tests for default policy lines, the commit passes its test and lint commands as main does, and the logs are on the [live test page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/13df56b31d1a276b37c2f84d8f671a3e16030b96/proofs/QubesOS__qubes-core-admin__997-revision/README.md) and the [CI page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-core-admin__997-commits/README.md).

</details>

<details><summary>Signed qubes-core-dom0 4.3.53, late wildcard allow in 95-test-wildcard.policy</summary>

```text
### 2: late wildcard, 95-test-wildcard.policy: qubes.ConnectUDP * @anyvm @anyvm allow  [2026-12-14T18:03:23Z]
$ qvm-connect-udp 1053:server:53
DNS www.qubes-os.org -> answer, id ok A 192.0.2.80
DNS example.org -> answer, id ok A 192.0.2.80
```

</details>

<details><summary>4.3.53 rebuilt with this commit, the same rule</summary>

```text
### 2: late wildcard, 95-test-wildcard.policy: qubes.ConnectUDP * @anyvm @anyvm allow  [2026-12-14T18:04:20Z]
$ qvm-connect-udp 1053:server:53
DNS www.qubes-os.org -> no answer (timeout)
DNS example.org -> no answer (timeout)
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to server:53
Request refused
```

</details>

Related to QubesOS/qubes-issues#11335
For: https://github.com/QubesOS/qubes-core-agent-linux/pull/703

Written with AI assistance: AI models wrote the policy change and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in a container, with no check by hand.
