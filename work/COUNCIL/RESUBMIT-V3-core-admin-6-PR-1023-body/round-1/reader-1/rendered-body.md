Any running qube can keep qubesd busy for many seconds with a single request, and each request makes qubes.xml larger. Other callers, including qvm-ls in dom0, wait.

The qube writes thousands of entries under /features-request/ in its own QubesDB and calls qubes.FeaturesRequest. The default policy allows every qube to call it. In its event loop, qubesd makes one QubesDB call per entry. An extension then sets every requested supported-rpc.* feature whose value is 1, and qubesd saves them in qubes.xml.

qubesd now refuses requests with more than 1024 features before reading any values. The four templates I checked request 70 to 83 features, well below 1024. Checking the key count up front limits both reads and storage.

A qube can still repeat requests for exactly 1024 features, each taking about a second.

[collapsed: Testing and verification]

[collapsed: Lab numbers]

[collapsed: Unit tests]

Written with AI assistance: AI models found the bug, wrote the fix, the tests and this text, and ran the tests on Qubes OS 4.3.2 and in a container, with no check by hand.
