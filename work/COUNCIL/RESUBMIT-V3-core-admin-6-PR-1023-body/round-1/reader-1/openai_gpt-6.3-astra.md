1. A qube can stall qubesd by requesting thousands of features and cause persistent growth in qubes.xml. The patch caps each request at 1024 features before qubesd reads their values.

2. Any running qube can delay other callers of qubesd, including someone running `qvm-ls` in dom0. The default policy permits the request. An extension also saves requested `supported-rpc.*` features in qubes.xml.

3. qubesd rejects requests containing more than 1024 features before reading their values.

4. Counting keys up front limits both the number of QubesDB reads and the amount saved per request. The four templates checked requested only 70 to 83 features, leaving considerable headroom.

5. Can repeated requests with different feature names still grow qubes.xml indefinitely? How expensive is listing the keys before checking their count? I'd also check whether legitimate third-party templates can exceed the limit and whether the tests cover exactly 1024 and 1025 entries.

6. I skimmed these sentences:
   - “An extension then sets every requested supported-rpc.* feature whose value is 1, and qubesd saves them in qubes.xml.”
   - “Written with AI assistance: AI models found the bug, wrote the fix, the tests and this text, and ran the tests on Qubes OS 4.3.2 and in a container, with no check by hand.”

7. Yes. I'd want to see how long other callers waited before and after the fix, and whether the tests measured cumulative growth in qubes.xml. The remaining one-second delay per accepted request makes the scope of the mitigation particularly relevant.
