# Round 6 (patch): what changed since the shape round

Only the commit message changed. The tree is the one the shape round (round 4) reviewed:

    commit reviewed in round 4: e4f94a412a1fdd805f0bdaf3ba4d98f85271a77c, tree e407fbde02ddf49a6655b1862e340c435581597d
    commit now:                 6fd1e920db7099126d614827b8234868733b5283, tree e407fbde02ddf49a6655b1862e340c435581597d
    git diff e4f94a41 HEAD:     0 lines

A critic of round 5 pointed at upstream commit 500709b (Marek Marczykowski-Górecki, 2024-06-15), which moved
this code from zipfile to unzip. The second paragraph of the message now refers to it. Diff of the message:

```diff
@@ -6,9 +6,9 @@
 API publishes any other symlink as is, so the web server can serve
 files outside the build.
 
-Unpack with zipfile instead, because it creates no symlinks. Then
-re-create only symlinks to a regular file in the same directory, the
-kind repo-add creates for Arch, and refuse an artifact with any other
-symlink. zipfile does not restore the stored modes and times, so the
-service umask decides the modes now.
+Unpack with zipfile again. It creates no symlinks, which is why commit
+500709b switched to unzip. Then re-create only symlinks to a regular
+file in the same directory, the kind repo-add creates for Arch, and
+refuse an artifact with any other symlink. zipfile does not restore the
+stored modes and times, so the service umask decides the modes now.
 
```

Upstream commit 500709b:

```
commit 500709be0c3f34375b4d8c4842416d9cd25e01ea
Author: Marek Marczykowski-Górecki
Date:   2024-06-15

    api: fix symlinks handling in gitlab artifacts

    zipfile module doesn't support symlinks in zip archives, change to unzip
subprocess.


diff --git a/api/gitlab_api.py b/api/gitlab_api.py
index 32710f5..25c7148 100755
--- a/api/gitlab_api.py
+++ b/api/gitlab_api.py
@@ -12,7 +12,6 @@ import os
 import json
 import time
 import requests
-import zipfile
 import tempfile
 import string
 import hmac
@@ -171,8 +170,8 @@ def run_test():
             f.flush()
             repo_dir = TARGET_REPO_DIR + '/' + buildid
             os.mkdir(repo_dir)
-            with zipfile.ZipFile(f.name, 'r') as repo_zip:
-                repo_zip.extractall(repo_dir)
+            subprocess.check_output(
+                ['unzip', '-q', f.name, '-d', repo_dir])
             # get rid of 'repo' dir nesting
             for subdir in os.listdir(repo_dir + '/repo'):
                 os.rename(repo_dir + '/repo/' + subdir, repo_dir + '/' + subdir)
@@ -249,8 +248,8 @@ def run_test_pr(comment_details):
             f.flush()
             repo_dir = TARGET_REPO_DIR + '/' + buildid
             os.mkdir(repo_dir)
-            with zipfile.ZipFile(f.name, 'r') as repo_zip:
-                repo_zip.extractall(repo_dir)
+            subprocess.check_output(
+                ['unzip', '-q', f.name, '-d', repo_dir])
             # get rid of 'repo' dir nesting
             for subdir in os.listdir(repo_dir + '/repo'):
                 os.rename(repo_dir + '/repo/' + subdir, repo_dir + '/' + subdir)
```
