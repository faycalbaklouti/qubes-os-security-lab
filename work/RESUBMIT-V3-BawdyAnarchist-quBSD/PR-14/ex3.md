A comment by the maintainer (BawdyAnarchist) on issue #2, 2022-03-29, answering "Out of curiosity, is HardenedBSD supported?". Verbatim, without the quoted question.

It's all written in shell script, and only makes calls to native FreeBSD commands, mostly jail, jexec, and zfs. So it probably should work just fine for HardenedBSD as well.

The installer script is somewhat manual, requiring that the user walk through all of the jail and virtual machine installer blue screens, so I think the installer script should also work.
