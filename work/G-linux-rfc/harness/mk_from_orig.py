#!/usr/bin/env python3
"""Apply the diff of an original tracker patch and commit it with a new message.
usage: mk_from_orig.py <worktree> <orig.patch> <msgfile>"""
import os, subprocess, sys
WT, P, M = sys.argv[1:4]
ENV = dict(os.environ, GIT_AUTHOR_NAME="faycalbaklouti", GIT_AUTHOR_EMAIL="uugzozefng@proton.me",
           GIT_COMMITTER_NAME="faycalbaklouti", GIT_COMMITTER_EMAIL="uugzozefng@proton.me",
           GIT_AUTHOR_DATE="2026-12-12T09:00:00+0000", GIT_COMMITTER_DATE="2026-12-12T09:00:00+0000")
subprocess.run(["git", "-C", WT, "apply", "--index", os.path.abspath(P)], check=True)
subprocess.run(["git", "-C", WT, "commit", "-q", "-F", os.path.abspath(M)], env=ENV, check=True)
