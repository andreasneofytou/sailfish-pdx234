CFLAGS ?= -O2
CFLAGS += -Wall $(shell pkg-config --cflags libgbinder glib-2.0)
LDLIBS += $(shell pkg-config --libs libgbinder glib-2.0)

all: droid-netd-stub

clean:
	rm -f droid-netd-stub

.PHONY: all clean
