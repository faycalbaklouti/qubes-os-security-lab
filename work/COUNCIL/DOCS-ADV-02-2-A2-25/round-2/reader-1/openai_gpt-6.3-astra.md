1. This advisory collects mostly low-severity Qubes OS bugs that fall outside the project's security threat model. The main finding is that a compromised update qube can override the user's choice of template repository, although the package must still carry a valid Qubes signature.

2. Users who select stable templates can receive signed testing or community templates instead. Users who explicitly allow U2F PIN management risk losing access to their security key. Backup restores can lose a verified chunk, although the final restore outcome is unknown. A long qrexec argument can leave the calling qube unreachable over qrexec until it restarts. The remaining findings affect particular configurations or individual components.

3. The linked `qvm-template` patches make dom0 enforce repository selection and reject disabled or unknown repositories. Other patches address individual findings. The advisory also corrects which qube loses qrexec and retracts the claim that an earlier patch fixed the backup race. That race remains unfixed.

4. Dom0 knows which repositories the user enabled and can enforce that choice independently of the update qube. Signature verification alone cannot distinguish a package from the selected channel from one signed by another trusted key.

5. I'd check whether the template fix also prevents the GUI from switching between two enabled repositories after displaying the first one. I'd also ask which fixes the control-flow check covers, since several findings have no fix, and whether the blanket threat-model conclusion is justified for the backup race given its unknown outcome.

6. I would have skimmed these sentences:

   - “An independent review downgraded this to LOW, as defence in depth.”
   - “The review rated it MEDIUM race hardening (`qsb_worthy: false`).”
   - “Rated LOW and outside the Qubes threat model.”
   - “On 18 December 2026 the qrexec item was corrected.”
   - “Models used: findings and most reviews by models the records don't name, review of the Whonix items by Kimi K3, patch repair and verification by Claude Opus 5.5, patch review by Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.”

7. There is no “Testing and verification” section in the rendered text. I'd open one if it distinguished the live results from the harness tests and identified which fixes were tested before and after. That's particularly relevant to the template fix, which was tested with mocks rather than a live installation.
