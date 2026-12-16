DELETE "I reproduced this on bare-metal Qubes OS 4.3.2." because the testing fold already gives the platform and version.
REPLACE "Fetching a folder replaced the .bashrc already in the target folder with the qube's copy." WITH "Fetching a folder overwrote the target folder's .bashrc with the qube's copy." because “overwrote” already implies the file existed.
DELETE "The user sees nothing." because the next sentence identifies the only visible sign.
REPLACE "The only visible sign is that Detect lists Salt's own folder names, such as `_grains`, as formulas." WITH "The only visible sign is Detect listing Salt folders such as `_grains` as formulas." because the shorter wording keeps the symptom and example.
REPLACE "This matters because Salt syncs custom modules" WITH "Salt syncs custom modules" because the sentence itself explains the security impact.
REPLACE "There are three causes in" WITH "Three causes in" because the list needs only a short introduction.
REPLACE "extracts every member of the archive, not only the requested name." WITH "extracts the entire archive, not just the requested name." because both phrases describe the same extraction behavior.
REPLACE "The check before it looks only for symlinks, so hard links, FIFOs and devices get through." WITH "The preceding check catches only symlinks, allowing hard links, FIFOs and devices." because the shorter wording retains every unchecked file type.
REPLACE "The check is also skipped when tar fails or gets SIGPIPE on a long listing." WITH "The check is skipped if tar fails or gets SIGPIPE on a long listing." because “also” adds nothing.
REPLACE "and filters the formula list down to plain names." WITH "and accepts only plain formula names." because the shorter wording preserves the restriction.
