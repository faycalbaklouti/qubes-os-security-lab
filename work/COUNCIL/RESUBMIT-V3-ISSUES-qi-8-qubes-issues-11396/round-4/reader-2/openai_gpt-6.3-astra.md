1. Split SSH loads keys in a Fedora vault but ignores the restrictions specified in `.ssh-add-option`. The issue is marked as a medium-priority security problem.

2. Users who rely on `.ssh-add-option` restrictions in a Fedora vault have their keys loaded without those restrictions.

3. Not stated.

4. Not stated.

5. Which restrictions are ignored? Can a client qube use a key in circumstances the user intended to forbid? Does the fix preserve normal key loading?

6. None. I read the entire title.

7. Yes. I'd want to see a restricted key used successfully before the fix and the same operation denied afterward. No testing section is visible here.
