1. The Windows qube installer reports a good signature. It then installs code from an unsigned commit into dom0.

2. Users running `qvm-create-windows-qube/install.sh` can end up with unsigned code in dom0 despite seeing “Good signature”.

3. Not stated.

4. Not stated.

5. Which commit does the installer verify, and which does it install? Can someone who lacks the signing key control the installed code?

6. None.

7. Yes. I’d want to see the verified and installed commit IDs and evidence that the installer accepts the unsigned commit.
