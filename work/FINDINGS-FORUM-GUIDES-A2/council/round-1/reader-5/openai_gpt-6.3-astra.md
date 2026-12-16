1. This is the evidence page for an audit of popular Qubes forum guides that change privileged parts of the system. It records which steps worked, which had unexpected results, and what evidence survives from the lab. The three main findings are documented separately.

2. Users following the Nvidia guide can lose boot options, although the resulting configuration wasn't boot-tested. The gaming guide's automation fails to hide or attach the PCI device, the CUDA guide's misspelled reset option is silently ignored, and RAM-backed qubes encounter write failures when their storage fills. The Waydroid firewall and login-time tips had no observed benefit in the tested setup.

3. It documents the checks, lab configuration, limitations and surviving evidence. It doesn't change Qubes or the guides themselves.

4. The original logs are missing, so the page distinguishes results supported by surviving files from observations taken from the December 13 reports. Keeping the three main findings separate makes this page useful as a reference for the other checks.

5. I'd ask for links to the December 13 reports supporting observations whose output is missing. I'd also check why the baseline script is described as a record of baseline facts when the baseline log is gone, and what supports the claim that the lab differences affected no finding.

6. I would have skimmed these sentences:

   - “It covers clean checks, other observations and the lab baseline.”
   - “They also cover the Salt code that copies `/srv` into management disposables and the installed pciback script.”
   - “The file also records the upstream checkouts used for source claims, GitHub data on qubes-issues#4321 and checks of links to external pages.”
   - “The files show the test qubes' lab prefix as `test-`.”
   - “Placeholders replace lab host names and addresses.”

7. There is no “Testing and verification” fold in the rendered text. If there were one, I'd open it to see which results I could independently check against surviving output, particularly given the missing logs.
