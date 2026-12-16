# qrexec-fuzz H6 (libxenvchan + qubes-core-vchan-xen wrapper).  make [COV=1] OUT=<dir>
HDIR := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
XEN := /srv/audit/qrexec-fuzz/work/vchan-src/xen
QV := /srv/audit/qrexec-fuzz/work/src/qubes-core-vchan-xen/vchan
OUT ?= /srv/audit/qrexec-fuzz/work/build/vchan
CC := clang
ifeq ($(COV),1)
INSTR := -fprofile-instr-generate -fcoverage-mapping
else
INSTR := -fsanitize=address,undefined -fno-sanitize-recover=all -fsanitize-address-use-after-scope
endif
CFLAGS := -g -O1 -fno-omit-frame-pointer -std=gnu11 -D_GNU_SOURCE -Wall -Wextra -Werror \
	$(INSTR) -fsanitize=fuzzer-no-link -I$(OUT)/inc -I$(XEN)/tools/libs/vchan -I$(QV)
# Xen builds tools without -Wextra; its io.c compares non-negative ints (bounded
# by the ring size) with size_t.  Relaxed for upstream files only.
UPSTREAM_CFLAGS := $(CFLAGS) -Wno-sign-compare

all: $(OUT)/h6_vchan_ring

$(OUT)/inc/libxenvchan.h: $(XEN)/tools/include/libxenvchan.h
	mkdir -p $(OUT)/inc && cp $< $@ && cp -r $(XEN)/tools/include/xen-tools $(OUT)/inc/
$(OUT)/io_hooked.c: $(XEN)/tools/libs/vchan/io.c $(HDIR)/make_hooked_io.py
	python3 $(HDIR)/make_hooked_io.py $< $@
$(OUT)/io_hooked.o: $(OUT)/io_hooked.c $(OUT)/inc/libxenvchan.h
	$(CC) $(UPSTREAM_CFLAGS) -c -o $@ $<
$(OUT)/init.o: $(XEN)/tools/libs/vchan/init.c $(OUT)/inc/libxenvchan.h
	$(CC) $(UPSTREAM_CFLAGS) -c -o $@ $<
$(OUT)/qubes_io.o: $(QV)/io.c $(OUT)/inc/libxenvchan.h
	$(CC) $(UPSTREAM_CFLAGS) -c -o $@ $<
$(OUT)/h6_vchan_ring.o: $(HDIR)/h6_vchan_ring.c $(OUT)/inc/libxenvchan.h
	$(CC) $(CFLAGS) -c -o $@ $<
$(OUT)/h6_vchan_ring: $(OUT)/h6_vchan_ring.o $(OUT)/io_hooked.o $(OUT)/init.o $(OUT)/qubes_io.o
	$(CC) $(INSTR) -fsanitize=fuzzer -o $@ $^

.PHONY: all
