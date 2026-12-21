# Author note for round 2

This text was cut in round 1. Some phrases must stay, for these reasons:

1. In Brief summary, "An attacker who controls the kernel of an unprivileged 64-bit PV domain", "The precondition is Xen 4.22 with FRED in use." and "I showed the leak in the Bochs emulator with FRED on an Intel CPU model" are the security grounds: who the attacker is and what it controls, the precondition, and what was shown, on what. Round 1 reworded the first and the last, and the project's mechanical check then failed because those statements were missing. Shorten around them, but keep the words "attacker", "controls" and "showed", and keep "emulator".
2. In Steps to reproduce, the sentence with the script names and the sentence with the test names are required: the issue must name the commands the proof runs.
3. In Additional information, the sentence with the staging and stable commit refs is required: the issue must give the upstream status with its refs.
4. The last line, the AI disclosure, stays as it is.
