# The harness cases. Source common.sh first.
#
# Each case has fragments taken from a patch file (or the init script) of
# the tree under test, a harness source, and a list of scenarios. A scenario
# marked "both" must pass before and after the fix. One marked "fix" must
# fail on the base tree and pass on the fixed tree.

CASES="emulator_type stubdom_pause device_remove mfn_hypercall pv_cmdline vbios_copy init_wait"

SCENARIOS_emulator_type="valid:both unknown:fix later:fix"
SCENARIOS_stubdom_pause="suspend_ok:both suspend_guest_fails:fix resume_ok:both resume_stubdom_fails:fix resume_info_fails:fix resume_stubdom_running:both resume_guest_fails:both resume_dominfo_lifecycle:fix resume_info_fails_lifecycle:fix"
SCENARIOS_device_remove="parse_ok:both fallback_path:both read_fails:fix read_fails_explicit_backend:fix unparseable:fix"
SCENARIOS_mfn_hypercall="ok:both not_hardware_domain:both bad_domid:both copy_fault:both too_many_pfns:fix out_of_memory:fix invalid_mfn:fix"
SCENARIOS_pv_cmdline="flag_present:both flag_absent:both reentrant:fix cached_calls:fix"
SCENARIOS_vbios_copy="registers_rom:both open_fails:both copies_image:fix"
SCENARIOS_init_wait="live_qemu_dash:both live_qemu_bash:both live_qemu_busybox:both dead_qemu_dash:fix dead_qemu_bash:fix dead_qemu_busybox:fix"

LIBVIRT_DIR=qubes-core-libvirt
XEN_DIR=qubes-vmm-xen
STUBDOM_DIR=qubes-vmm-xen-stubdom-linux

# compile_c CASE FRAGMENT_DEFINES...  (run from the build directory)
compile_c() {
    local name="$1"; shift
    # shellcheck disable=SC2086
    if ! cc $CFLAGS_BASE $EXTRA_CFLAGS "$@" -o "$name" "$HARNESS_DIR/$name.c"; then
        echo "harness $name did not compile for $TREE_NAME" >&2
        exit 2
    fi
}

# build_case CASE TREES_ROOT TREE_NAME BUILD_DIR
# TREES_ROOT holds one checkout per repository; TREE_NAME is base or fixed.
build_case() {
    local name="$1" root="$2"
    TREE_NAME="$3"
    local b="$4" lv="$root/$LIBVIRT_DIR" xen="$root/$XEN_DIR" st="$root/$STUBDOM_DIR"
    EXTRA_CFLAGS=""
    mkdir -p "$b"
    cd "$b" || exit 1
    case "$name" in
    emulator_type)
        fragment "$b/emulator.inc" "$lv/0003-libxl-Stubdom-emulator-type.patch" \
            '^ *def->emulator = virXPathString' '^ */\* analysis of the disk devices' || exit 2
        # The unfixed code tests the unsigned enum for a negative value,
        # which GCC warns about and then removes.
        EXTRA_CFLAGS="-Wno-type-limits"
        compile_c emulator_type "-DEMULATOR_FRAGMENT=\"$b/emulator.inc\""
        ;;
    stubdom_pause)
        local p="$lv/0006-libxl-pause-also-stubdomain-if-any-while-pausing-a-d.patch"
        fragment "$b/suspend.inc" "$p" '!= VIR_DOMAIN_PAUSED\) \{$' || exit 2
        # The unfixed patch stops its context inside the guest pause error
        # report. The rest is unchanged libvirt code.
        if ! tail -n1 "$b/suspend.inc" | grep -qx ' *}'; then
            printf '                           vm->def->id);\n            goto endjob;\n        }\n' >>"$b/suspend.inc"
        fi
        fragment "$b/resume.inc" "$p" '== VIR_DOMAIN_PAUSED\) \{$' || exit 2
        compile_c stubdom_pause "-DSUSPEND_FRAGMENT=\"$b/suspend.inc\"" \
            "-DRESUME_FRAGMENT=\"$b/resume.inc\""
        ;;
    device_remove)
        local p="$xen/0606-libxl-do-not-require-filling-backend_domid-to-remove.patch"
        fragment "$b/live_path.inc" "$p" \
            '^const char \*libxl__live_device_backend_path\(' \
            '^char \*libxl__domain_device_libxl_path' || exit 2
        # From the declarations to the first call after the new checks. The
        # lines between the hunks of the function differ between the trees,
        # so the harness declares "libxl_dominfo info;" and "int rc = 0;".
        ACROSS_HUNKS=1 fragment "$b/remove.inc" "$p" \
            '^ *const char \*be_path = libxl__live_device_backend_path' \
            '^ *rc = libxl__get_domid\(' || exit 2
        sed -i -e '/^ *libxl_dominfo info;$/d' -e '/^ *int rc = 0;$/d' "$b/remove.inc"
        compile_c device_remove "-DLIVE_PATH_FRAGMENT=\"$b/live_path.inc\"" \
            "-DREMOVE_FRAGMENT=\"$b/remove.inc\""
        ;;
    mfn_hypercall)
        fragment "$b/mfn.inc" "$xen/1200-hypercall-XENMEM_get_mfn_from_pfn.patch" \
            '^static int get_mfn_from_pfn' '^long arch_memory_op' || exit 2
        compile_c mfn_hypercall "-DMFN_FRAGMENT=\"$b/mfn.inc\""
        ;;
    pv_cmdline)
        fragment "$b/cmdline.inc" \
            "$xen/1014-libxl-conditionally-allow-PCI-passthrough-on-PV-with.patch" \
            '^bool libxl__is_insecure_pv_passthrough_enabled' \
            '^int libxl__device_pci_setdefault' || exit 2
        EXTRA_CFLAGS="-Wl,--wrap=fopen"
        compile_c pv_cmdline "-DCMDLINE_FRAGMENT=\"$b/cmdline.inc\""
        printf 'root=/dev/xvda1 qubes.enable_insecure_pv_passthrough quiet\n' >cmdline-flag_present
        printf 'root=/dev/xvda1 quiet\n' >cmdline-default
        ;;
    vbios_copy)
        fragment "$b/vbios.inc" "$st/qemu/patches/0017-IGD-improve-legacy-vbios-handling.patch" \
            '^static void xen_pt_direct_vbios_copy' '^/\* Refer to Seabios' || exit 2
        EXTRA_CFLAGS="-Wl,--wrap=open"
        compile_c vbios_copy "-DVBIOS_FRAGMENT=\"$b/vbios.inc\""
        truncate -s $((0xe0000)) devmem.img
        printf '\x55\xaa\x40\xeb' | dd of=devmem.img bs=1 seek=$((0xc0000)) conv=notrunc status=none
        ;;
    init_wait)
        # The harness is a shell script; nothing to compile.
        cp "$st/rootfs/init" "$b/init"
        ;;
    esac
}

# run_case CASE SCENARIO BUILD_DIR   (prints the harness output, returns its status)
run_case() {
    local name="$1" scenario="$2" b="$3"
    export ASAN_OPTIONS=detect_leaks=1:abort_on_error=0
    export UBSAN_OPTIONS=print_stacktrace=1
    case "$name" in
    pv_cmdline)
        local f="$b/cmdline-default"
        [ "$scenario" = flag_present ] && f="$b/cmdline-flag_present"
        FAKE_CMDLINE="$f" "$b/pv_cmdline" "$scenario"
        ;;
    vbios_copy)
        local f="$b/devmem.img"
        [ "$scenario" = open_fails ] && f="$b/no-such-devmem.img"
        FAKE_DEV_MEM="$f" "$b/vbios_copy" "$scenario"
        ;;
    init_wait)
        bash "$HARNESS_DIR/init_wait.sh" "$b/init" "$scenario"
        ;;
    *)
        "$b/$name" "$scenario"
        ;;
    esac
}
