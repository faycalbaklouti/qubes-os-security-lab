Hardcoding slot 2 in `yk-auth` means that users with their chalresp login on slot 1 have to be careful when upgrading dom0.  This commit reads the slot from `$CONFIG_DIR/yk-slot` instead.

On a bit of a tangent, but having one config file per user-configurable parameter is somewhat strange.  I wasn't sure whether to create a `yk-config` file and combine (at least) `yk-vm` and `yk-slot` in that file.
