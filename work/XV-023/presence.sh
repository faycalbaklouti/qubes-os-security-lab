
f=tools/libs/light
echo "-- soft reset: GCNEW(srs) / build_state_init in do_domain_soft_reset / domid_out / rename"; awk '/^static int do_domain_soft_reset/,/^}/' $f/libxl_create.c | grep -c -E "GCNEW\(srs\)|domid_out = &domid_out"; awk '/^static int do_domain_soft_reset/,/^}/' $f/libxl_create.c | grep -c "build_state_init"; grep -c "failed to rename dm save file" $f/libxl_create.c
echo "-- soft_reset_dm_suspended uses rc?"; awk '/^static void soft_reset_dm_suspended\(libxl__egc \*egc,$/{c++} c==2' $f/libxl_create.c | head -0; awk '/^static void soft_reset_dm_suspended/,/^}/' $f/libxl_create.c | grep -c -E "if \(rc\)"
echo "-- vga grant after spawn"; grep -c "libxl__grant_vga_iomem_permission(gc, domid, d_config)" $f/libxl_create.c
echo "-- backend_watch_callback free_ao branches"; awk '/^static void backend_watch_callback/,/^}/' $f/libxl_device.c | grep -c "free_ao = true"
echo "-- remove_device LOGD after generic_remove"; awk '/^static int remove_device/,/^}/' $f/libxl_device.c | grep -c "libxl__device_backend_path(gc, dev)"
echo "-- events_handler stack ddomain"; awk '/^int libxl_device_events_handler/,/^}/' $f/libxl_device.c | grep -c "libxl__ddomain ddomain;"
echo "-- add_async unchecked generic_add"; awk '/^void libxl__device_add_async/,/^}/' $f/libxl_device.c | grep -c -E "^        libxl__device_generic_add\(gc, t, device,"
echo "-- live backend path (patch 605)"; grep -c "libxl__live_device_backend_path(gc, aodev->dev)" $f/libxl_device.c
echo "-- disk eject frontend path / memset / no xswatch_init"; grep -c "const char \*libxl_path = libxl__domain_device_frontend_path" $f/libxl_disk.c; grep -c "memset(evg, 0, sizeof(\*evg));" $f/libxl_disk.c; grep -c "libxl__ev_xswatch_init" $f/libxl_disk.c
echo "-- cdrom stubdom aodev / done"; grep -c "libxl__initiate_device_generic_remove(egc, &cis->aodev)" $f/libxl_disk.c; grep -c "doesn't work for stub domains" $f/libxl_disk.c
echo "-- find_local_path domname check"; grep -c "if (disk->backend_domname != NULL) {" $f/libxl_disk.c
echo "-- qmp proxy pid/state"; grep -c "image/qmp-proxy-pid" $f/libxl_dm.c; grep -c '"/qmp-proxy-state"' $f/libxl_dm.c; grep -c "int need_pvqemu = libxl__need_xenpv_qemu(gc, &sdss->dm_config);" $f/libxl_dm.c
