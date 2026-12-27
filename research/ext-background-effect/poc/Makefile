PROTO   := protocols
GEN     := build
CFLAGS  ?= -O2 -g -Wall -Wextra -Wno-unused-parameter
PKGS    := wayland-client cairo libsystemd

XMLS    := xdg-shell wlr-layer-shell-unstable-v1 ext-background-effect-v1
GEN_C   := $(addprefix $(GEN)/,$(addsuffix -protocol.c,$(XMLS)))
GEN_H   := $(addprefix $(GEN)/,$(addsuffix -client-protocol.h,$(XMLS)))

all: $(GEN)/glassdemo

$(GEN):
	mkdir -p $(GEN)

$(GEN)/%-client-protocol.h: $(PROTO)/%.xml | $(GEN)
	wayland-scanner client-header $< $@

$(GEN)/%-protocol.c: $(PROTO)/%.xml | $(GEN)
	wayland-scanner private-code $< $@

$(GEN)/glassdemo: glassdemo.c $(GEN_C) $(GEN_H)
	$(CC) $(CFLAGS) -I$(GEN) -o $@ glassdemo.c $(GEN_C) \
		$$(pkg-config --cflags --libs $(PKGS)) -lm

clean:
	rm -rf $(GEN)

.PHONY: all clean
