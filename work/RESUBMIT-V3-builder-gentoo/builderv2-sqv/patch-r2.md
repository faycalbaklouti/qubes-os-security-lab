# Patch for review: new PR to QubesOS/qubes-builderv2 (1 commit on main a2cc57b), round 2

```diff
From 241bb7628c7c756053b333602ec64c9775d28983 Mon Sep 17 00:00:00 2001
From: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>
Date: Thu, 17 Dec 2026 01:04:07 +0000
Subject: [PATCH] Install 'sequoia-sqv' in build container

The Gentoo template build needs sqv inside the executor to verify the
stage3 and Portage snapshot signatures
(QubesOS/qubes-builder-gentoo#15). The host dependency lists already
have it, but the Fedora executor images and the Qubes executor package
list don't.

QubesOS/qubes-issues#11386
---
 dependencies-fedora-qubes-executor.txt | 1 +
 dockerfiles/fedora-mock.Dockerfile     | 1 +
 dockerfiles/fedora.Dockerfile          | 1 +
 3 files changed, 3 insertions(+)

diff --git a/dependencies-fedora-qubes-executor.txt b/dependencies-fedora-qubes-executor.txt
index e689437..14f6737 100644
--- a/dependencies-fedora-qubes-executor.txt
+++ b/dependencies-fedora-qubes-executor.txt
@@ -27,6 +27,7 @@ reprepro
 rpm-build
 rpmdevtools
 rsync
+sequoia-sqv
 systemd-udev
 tree
 wget
diff --git a/dockerfiles/fedora-mock.Dockerfile b/dockerfiles/fedora-mock.Dockerfile
index b9cb95c..e4cc2cf 100644
--- a/dockerfiles/fedora-mock.Dockerfile
+++ b/dockerfiles/fedora-mock.Dockerfile
@@ -37,6 +37,7 @@ RUN dnf -y update && \
         rpm-build \
         rpmdevtools \
         rsync  \
+        sequoia-sqv \
         systemd-udev \
         sudo \
         tree \
diff --git a/dockerfiles/fedora.Dockerfile b/dockerfiles/fedora.Dockerfile
index ec0834b..3d8c874 100644
--- a/dockerfiles/fedora.Dockerfile
+++ b/dockerfiles/fedora.Dockerfile
@@ -33,6 +33,7 @@ RUN dnf -y update && \
         rpm-build \
         rpmdevtools \
         rsync  \
+        sequoia-sqv \
         systemd-udev \
         tree \
         wget \
-- 
2.43.0

```
