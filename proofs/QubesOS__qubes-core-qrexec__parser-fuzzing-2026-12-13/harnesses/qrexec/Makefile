# qrexec-fuzz qrexec harnesses.  make SRC=<qubes-core-qrexec checkout> OUT=<dir> [COV=1]
HDIR := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
CC := clang
ifeq ($(COV),1)
INSTR := -fprofile-instr-generate -fcoverage-mapping
else
INSTR := -fsanitize=address,undefined -fno-sanitize-recover=all -fsanitize-address-use-after-scope
endif
CFLAGS := -g -O1 -fno-omit-frame-pointer -std=gnu11 -D_GNU_SOURCE \
	-DFUZZING_BUILD_MODE_UNSAFE_FOR_PRODUCTION -Wall -Wextra -Werror \
	$(INSTR) -fsanitize=fuzzer-no-link \
	-I$(HDIR) -I$(SRC)/libqrexec -I$(SRC)/daemon -I$(SRC)/agent
LDFLAGS := $(INSTR) -fsanitize=fuzzer
# Upstream files only: fuzz mode turns LOG()/PERROR() into empty macros, which
# leaves their arguments unused.  Harness files keep the full warning set.
UPSTREAM_CFLAGS := $(CFLAGS) -Wno-unused-parameter -Wno-unused-variable -Wno-unused-but-set-variable

LIBQ_SRC := $(wildcard $(SRC)/libqrexec/*.c)
LIBQ_O := $(patsubst $(SRC)/libqrexec/%.c,$(OUT)/lq-%.o,$(LIBQ_SRC))

all: $(OUT)/h1_daemon_agentmsg $(OUT)/h2_process_io $(OUT)/h3_agent_ctrl $(OUT)/h4_toml

$(OUT):
	mkdir -p $@
$(OUT)/lq-process_io.o: EXTRA := -include $(HDIR)/u21_track.h
$(OUT)/lq-%.o: $(SRC)/libqrexec/%.c | $(OUT)
	$(CC) $(UPSTREAM_CFLAGS) $(EXTRA) -c -o $@ $<
$(OUT)/daemon-common.o: $(SRC)/daemon/qrexec-daemon-common.c | $(OUT)
	$(CC) $(UPSTREAM_CFLAGS) -c -o $@ $<
$(OUT)/agent-data.o: $(SRC)/agent/qrexec-agent-data.c | $(OUT)
	$(CC) $(UPSTREAM_CFLAGS) -c -o $@ $<
$(OUT)/%.o: $(HDIR)/%.c | $(OUT)
	$(CC) $(CFLAGS) -c -o $@ $<

$(OUT)/h1_daemon_agentmsg: $(OUT)/h1_daemon_agentmsg.o $(OUT)/daemon-common.o $(LIBQ_O) $(OUT)/u21fuzz.o
	$(CC) $(LDFLAGS) -o $@ $^
$(OUT)/h2_process_io: $(OUT)/h2_process_io.o $(OUT)/daemon-common.o $(OUT)/agent-data.o $(LIBQ_O) $(OUT)/u21fuzz.o
	$(CC) $(LDFLAGS) -o $@ $^
$(OUT)/h3_agent_ctrl: $(OUT)/h3_agent_ctrl.o $(OUT)/agent-data.o $(LIBQ_O) $(OUT)/u21fuzz.o
	$(CC) $(LDFLAGS) -o $@ $^
$(OUT)/h4_toml: $(OUT)/h4_toml.o $(LIBQ_O) $(OUT)/u21fuzz.o
	$(CC) $(LDFLAGS) -o $@ $^

.PHONY: all
