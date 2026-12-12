# C xenstored harness for the XS_RELEASE and XS_INTRODUCE fixes

The harness links the real `tools/xenstored/*.c` from a xen.git tree with ASan and UBSan and mocks only the Xen libraries. `test.c` replays the requests that `libxl` sends.

```sh
bash build.sh /path/to/xen xs
./xs <mode>
```

`logs/matrix.txt` has the results for unpatched `staging` `fd1959f8f6f5` (`pre`), with patch 1 (`A`), with patch 2 (`B`), with both (`AB`), and with the older bundle 03 (`b03`). One log per variant and mode is in `logs/`. The modes are described in the notes next to this folder.

Evidence tier: harness. No end-to-end soft reset was run on a Xen host.

The build directory prefix in the logs is shortened to `<build>/`; nothing else in them was changed.
