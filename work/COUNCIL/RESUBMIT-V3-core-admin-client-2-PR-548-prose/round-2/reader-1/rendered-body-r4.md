`qvm-pci ls -s QUBE` lists every qube's assignments instead of just QUBE's. The same happens with qvm-usb and qvm-block. Since 922bce8, list_devices() passes an empty qube list to include assignments where the selected qube is the backend. This loses the selection.

list_devices() again passes the selected qubes. _load_devices() still reads the assignments of all qubes. It keeps an assignment only when a selected qube holds it or is the backend of the device. A listed device still shows every qube it is assigned to.  

[collapsed: Testing and verification]

[collapsed: Before and after: qvm-pci and qvm-block ls -s work]

Fixes QubesOS/qubes-issues#9890

Written with AI assistance: a user reported the problem. AI models wrote the fix, the test and this description, and ran the tests in a Qubes OS 4.3.2 lab and in the CI container, with no step checked by hand.
