REPLACE "I saw this with xenvbd version <version>" WITH "I saw this with xenvbd <public-ip>" because the version number is unambiguous.
REPLACE "in the functions named below" WITH "in the functions below" because the function names follow.
REPLACE "reporting this as a normal bug and not as a security issue." WITH "reporting this as a bug, not a security issue." because the distinction is clear without “normal”.
REPLACE "In my run with the shipped driver the write returned success, and a scan" WITH "With the shipped driver, the write succeeded. A scan" because the output immediately below documents the run.
REPLACE "My script starts that process only so that I can recognize its data." WITH "My script starts that process only to identify its data." because the shorter phrase explains the same purpose.
REPLACE "A fix has to stop the sector size from changing under Windows, and it" WITH "A fix must keep the sector size stable under Windows and" because this states the requirement directly.
REPLACE "I built db1af4dede92 with the EWDK, once unmodified and once with all" WITH "I built db1af4dede92 with the EWDK, unmodified and with all" because the two build variants are explicit.
REPLACE "Without change 1, two more test builds failed the first writes after the" WITH "Both builds without change 1 failed the first writes after the" because the following sentence identifies both builds.
