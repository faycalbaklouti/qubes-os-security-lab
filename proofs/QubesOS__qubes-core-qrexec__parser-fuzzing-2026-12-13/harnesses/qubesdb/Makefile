# qrexec-fuzz H5 (qubesdb daemon).  make SRC=<qubes-core-qubesdb checkout> OUT=<dir> [COV=1]
HDIR := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
CC := clang
ifeq ($(COV),1)
INSTR := -fprofile-instr-generate -fcoverage-mapping
else
INSTR := -fsanitize=address,undefined -fno-sanitize-recover=all -fsanitize-address-use-after-scope
endif
CFLAGS := -g -O1 -fno-omit-frame-pointer -std=gnu11 -D_GNU_SOURCE -DFUZZING_BUILD_MODE_UNSAFE_FOR_PRODUCTION=1 \
	-Wall -Wextra -Werror $(INSTR) -fsanitize=fuzzer-no-link -I$(SRC)/fuzz -I$(SRC)/daemon -I$(SRC)/include
# Upstream db-cmds.c compares int with size_t and has unused parameters under
# -Wextra (its own build does not use -Wextra).  Relaxed for upstream files only.
UPSTREAM_CFLAGS := $(CFLAGS) -Wno-sign-compare -Wno-unused-parameter

all: $(OUT)/h5_qdb_seq

$(OUT):
	mkdir -p $@
$(OUT)/db-cmds.o: $(SRC)/daemon/db-cmds.c | $(OUT)
	$(CC) $(UPSTREAM_CFLAGS) $(DBCMDS_EXTRA) -include $(HDIR)/qdb_mock.h -c -o $@ $<
$(OUT)/db-core.o: $(SRC)/daemon/db-core.c | $(OUT)
	$(CC) $(UPSTREAM_CFLAGS) -c -o $@ $<
$(OUT)/buffer.o: $(SRC)/daemon/buffer.c | $(OUT)
	$(CC) $(UPSTREAM_CFLAGS) -c -o $@ $<
$(OUT)/h5_qdb_seq.o: $(HDIR)/h5_qdb_seq.c | $(OUT)
	$(CC) $(CFLAGS) -c -o $@ $<
$(OUT)/h5_qdb_seq: $(OUT)/h5_qdb_seq.o $(OUT)/db-cmds.o $(OUT)/db-core.o $(OUT)/buffer.o
	$(CC) $(INSTR) -fsanitize=fuzzer -o $@ $^

.PHONY: all
