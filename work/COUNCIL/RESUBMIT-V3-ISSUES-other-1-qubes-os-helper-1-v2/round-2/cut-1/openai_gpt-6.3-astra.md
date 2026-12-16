REPLACE "I showed this on bare-metal Qubes OS 4.3.2. In my test, fetching" WITH "On bare-metal Qubes OS 4.3.2, fetching" because the observed result already establishes what the test showed.
REPLACE "The check before it looks only for symlinks" WITH "The preceding check detects only symlinks" because this states the same limitation more directly.
REPLACE "/srv/salt matters because Salt" WITH "Salt" because the following sentence explains the consequence directly.
REPLACE "and `top.sls` decides which states a highstate applies." WITH "and `top.sls` selects the states to apply." because the same sentence already names the highstate.
REPLACE "Until you install the fix, don't fetch folders or copy formulas from a qube you don't trust with dom0." WITH "Until then, don't fetch folders or copy formulas from a qube you don't trust with dom0." because the preceding sentence identifies the fix.
REPLACE "I called the tabs' functions with the same arguments without clicking the GUI buttons. I ran the generated script with `bash -c` as the GUI does." WITH "I called the tabs' functions with the GUI's arguments and ran the generated script with `bash -c` as the GUI does, without clicking the buttons." because both sentences describe the same test procedure.
REPLACE "Full logs are on the [proof page]" WITH "Full logs: [proof page]" because the link needs only a label.
