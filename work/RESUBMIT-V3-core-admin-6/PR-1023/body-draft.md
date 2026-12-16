Any running qube can keep qubesd busy for many seconds with a single request, and each request makes qubes.xml larger. While this happens, other callers wait. In my lab, qvm-ls in dom0 waited up to 21.7 s.

To do this, the qube writes thousands of entries under /features-request/ in its own QubesDB and then calls qubes.FeaturesRequest, which the default policy allows from every qube. qubesd reads each entry with its own QubesDB call inside its event loop. An extension then sets every requested supported-rpc.* feature whose value is 1, and qubesd saves them in qubes.xml.

With this change, qubesd refuses a request with more than 1024 features before it reads any value. The four templates I checked request 70 to 83 features, so 1024 leaves a wide margin. The check sits where the key list enters, so it limits both the reads and what is stored.

One limit remains: a request with exactly 1024 features still takes about a second, and a qube can repeat it.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 in a nested KVM lab, so the times only show the order of magnitude. The normal user of an app qube sent the requests. A request with 20,000 features held qubesd for 22.5 s on stock qubes-core-dom0 4.3.53 and for 16.7 s on unmodified main. With this change, qubesd refused the same request in 0.5 s and stored nothing. The qube's own post-install scripts still stored their 42 supported-rpc.* features, and the 23 tests in qubes/tests/api_misc.py pass. I didn't test on real hardware, during a template package upgrade, or with the rest of 4.4 in dom0. Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/af7cdf61766d6fbc1475618f462f57786aaf787e/proofs/QubesOS__qubes-core-admin__1023/README.md

</details>

<details><summary>Lab numbers</summary>

A request with 20,000 features:

| dom0 build | Request | Longest qvm-ls | qubes.xml growth |
|---|---|---|---|
| stock 4.3.53 | 22.5 s | 21.7 s | 1.19 MB |
| unmodified main d6f47cb4 | 16.7 s | 16.2 s | 1.19 MB |
| this branch | refused in 0.5 s | 0.14 s | none |
| stock again | 21.0 s | | |

- 1025 features: refused with nothing stored on this branch, accepted on the other builds.
- 1024 features: accepted in all runs, in 1.3 s on this branch.
- A refused request exits with code 2 in the qube, and qubesd logs `ProtocolError('Too many features requested')`.

</details>

<details><summary>Unit tests</summary>

- With the check removed, only `test_004_features_request_too_many` fails.
- With `<=` changed to `<`, only `test_005_features_request_max` fails.

</details>
