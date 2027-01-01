#!/bin/bash
# Runs the error path of pci_assign_dev_load_option_rom() from QEMU patch
# 0016, when the sysfs ROM cannot be read, against a model of the QEMU
# object and memory region reference counts. The check then does what the IGD
# fallback of patch 0017 does: it sets up the same embedded region again.
#
# usage: igd_rom_error.sh PATCH_0016 QEMU_TREE
#
# The lines of the error path come from the new-file side of the patch. The
# model follows system/memory.c and qom/object.c of QEMU_TREE: the region is
# a child of its owner and holds the only reference of that child,
# memory_region_unref() drops a reference on the owner, and object_unparent()
# removes the child and finalizes it. Exit status: 0 the owner keeps its
# reference and the region is gone, 1 it does not, 2 setup error.
set -u
patch_file="$1"
qemu="$2"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
. "$here/common.sh"

run_dir="$(mktemp -d /tmp/igd-rom-error.XXXXXX)"
trap 'rm -rf "$run_dir"' EXIT

anchor() { # file regex what
    if ! grep -qE "$2" "$qemu/$1"; then
        echo "QEMU source no longer matches the model: $3 ($1)" >&2
        exit 2
    fi
}
anchor system/memory.c '^    if \(mr && mr->owner\) \{$' "memory_region_unref() uses the owner"
anchor system/memory.c '^        object_unref\(mr->owner\);$' "memory_region_unref() drops the owner reference"
anchor system/memory.c '^        object_property_add_child\(owner, name_array, OBJECT\(mr\)\);$' "a region is a child of its owner"
anchor system/memory.c '^        object_unref\(OBJECT\(mr\)\);$' "the child property holds the only reference"
anchor system/memory.c '^    mr->destructor\(mr\);$' "finalizing frees the RAM block"
anchor qom/object.c '^void object_unparent\(Object \*obj\)$' "object_unparent()"

fragment "$run_dir/error_path.inc" "$patch_file" '^        warn_report\("pci-assign: Cannot read from host' '^    }$' || exit 2
echo '    }' >>"$run_dir/error_path.inc"

cat >"$run_dir/model.c" <<'EOF'
#include <stdio.h>
#include <stdlib.h>
#include <sys/stat.h>

typedef struct Object { int refcount; struct Object *parent; int finalized; } Object;
typedef struct { Object obj; Object *owner; int ram_freed; } MemoryRegion;
typedef struct { Object obj; MemoryRegion rom; } PCIDevice;

#define OBJECT(x) ((Object *)(x))
#define warn_report(...) do { printf("warn: " __VA_ARGS__); printf("\n"); } while (0)

static int children_of_device;
static int problems;

static void object_unref(Object *o)
{
    if (--o->refcount == 0)
        o->finalized = 1;
}

__attribute__((unused)) static void memory_region_unref(MemoryRegion *mr)
{
    if (mr && mr->owner)
        object_unref(mr->owner);
}

__attribute__((unused)) static void object_unparent(Object *o)
{
    if (o->parent) {
        o->parent = NULL;
        children_of_device--;
        ((MemoryRegion *)o)->ram_freed = 1;
        object_unref(o);
    }
}

static void memory_region_init_ram(MemoryRegion *mr, PCIDevice *owner)
{
    if (mr->obj.parent) {
        printf("region set up again while it is still a child of the device\n");
        problems++;
    }
    mr->obj.refcount = 1;
    mr->obj.parent = OBJECT(owner);
    mr->obj.finalized = 0;
    mr->owner = OBJECT(owner);
    mr->ram_freed = 0;
    children_of_device++;
}

static void *load(PCIDevice *dev)
{
    static char buf[4096];
    void *ptr = buf;
    FILE *fp = fopen("/dev/null", "r");
    struct stat st = { .st_size = sizeof(buf) };
    const char *rom_file = "rom";

    if (!fp)
        exit(2);
    memory_region_init_ram(&dev->rom, dev);
    if (!fread(ptr, 1, st.st_size, fp)) {
#include "error_path.inc"
    fclose(fp);
    return ptr;
close_rom:
    fclose(fp);
    return ptr == buf ? ptr : NULL;
}

int main(void)
{
    PCIDevice dev = { .obj = { .refcount = 1 } };
    void *ret = load(&dev);

    if (ret) {
        printf("error path returned a buffer\n");
        problems++;
    }
    if (dev.obj.refcount != 1 || dev.obj.finalized) {
        printf("the device lost a reference: refcount %d\n", dev.obj.refcount);
        problems++;
    }
    if (children_of_device != 0 || !dev.rom.ram_freed) {
        printf("the failed ROM region stays a child of the device (%d children), RAM freed: %d\n",
               children_of_device, dev.rom.ram_freed);
        problems++;
    }
    memory_region_init_ram(&dev.rom, &dev);
    if (children_of_device != 1 || dev.obj.refcount != 1 || problems > 1) {
        printf("fallback setup left an inconsistent state\n");
    }
    return problems ? 1 : 0;
}
EOF

if ! gcc -std=gnu11 -g -O1 -fsanitize=address,undefined -fno-sanitize-recover=undefined \
        -Wall -Wextra -Werror -I"$run_dir" -o "$run_dir/model" "$run_dir/model.c" 2>"$run_dir/cc.out"; then
    cat "$run_dir/cc.out" >&2
    exit 2
fi
"$run_dir/model"
