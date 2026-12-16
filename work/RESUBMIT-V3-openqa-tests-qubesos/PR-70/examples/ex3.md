In commit ef7fbce SecureDrop introduced the parameterization of 'sys-whonix' because it included a custom 'sd-whonix' which also needed to have it's firstboot prompts dismissed. Now that the SecureDrop Workstation no longer has 'sd-whonix', there is no case for needing this parameterization.

This essentially reverts the whonix-relevant portion of the [above-referenced commit](https://github.com/QubesOS/openqa-tests-qubesos/commit/ef7fbcecb2a76ce57d1b03e782988c53efae15f7#diff-28b3e18f2f6d4fcf9026f33adfa89d43b8ee8e577226ca2eb73ddc1eea34e459).
