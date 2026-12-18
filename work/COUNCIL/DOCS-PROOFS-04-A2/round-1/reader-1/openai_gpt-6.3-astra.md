1. This updates 26 test records for qubes-core-admin and qubes-core-agent-linux. It explains what each test demonstrated, which revision it covered, and where to find newer evidence. It also identifies withdrawn findings and fixes that were never submitted.

2. Readers can mistake a successful test of an earlier revision for proof of the current PR, or a withdrawn finding for an outstanding security issue. The individual pages describe the problems affecting Qubes users, but the reason for updating the collection as a whole is not stated.

3. The change puts the observed behavior and results first, adds links to newer test records, and distinguishes live tests from unit tests and untested cases. It also records the status of the associated PRs and corrects earlier claims.

4. The individual explanations make sense: a changed implementation needs its own evidence, while a commit split that leaves the tested code identical can reuse the existing results. The reason for choosing this particular documentation format is not stated.

5. I would check the links to newer records, the stated PR statuses and the correspondence between tested and submitted code. Three passages need particular attention:

   - #1022 says the daemon started the GUI, but the limitations say only the decision to start it was observed. No window appeared.
   - #1036 reports removal from QubesDB after 0.9 seconds, but the firewall still passed 17 UDP packets and 4 TCP SYNs. I would put that qualification beside the opening result.
   - #1021 says only unit tests ran on the nested system, but the same page describes a nested test with `losetup -r`. Which runs does “only” refer to?

6. I would have skipped these sentences, particularly where they repeat information already given in the result, version table or file list:

   - “This page tested an earlier head of the PR.”
   - “Both answers are accepted.”
   - “The error path in `qubes/backup.py` gains 10 lines and loses 4, half of them comments.”
   - “Every S3 run on this page counts.”
   - “Every check passed.”
   - “The base is upstream `main` at `d6f47cb4`.”
   - “This is the second version of this proof.”
   - “The original live runs used the same `zfs.py` as this commit.”
   - “Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, other steps as in the table above.”
   - “Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, earlier steps by models this record does not name.”
   - “Written with AI assistance.”

7. There is no “Testing and verification” section to open in the supplied text. These pages are themselves the verification records. I would follow the links to the revised tests before merging an associated PR, particularly where the implementation changed after the run described here.
