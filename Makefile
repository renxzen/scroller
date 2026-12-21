COBC ?= cobc
COBC_FLAGS ?= -x -O2 -free -Wall
PREFIX ?= $(HOME)/.local/bin

.PHONY: all build install test check clean

all: build

build:
	$(COBC) $(COBC_FLAGS) -o scroller src/scroller.cob

install: build
	mkdir -p $(PREFIX)
	install -m 755 scroller $(PREFIX)/scroller

check:
	$(COBC) -fsyntax-only -free -Wall src/scroller.cob

test: build
	@set -e; \
	TMP=$$(mktemp -d); \
	FAKE_BIN=$$(mktemp -d); \
	trap 'rm -rf "$$TMP" "$$FAKE_BIN"; pkill -f "scroller --cleanup-after" 2>/dev/null || true' EXIT; \
	printf '#!/bin/sh\nexit 0\n' > "$$FAKE_BIN/open"; \
	printf '#!/bin/sh\nexit 0\n' > "$$FAKE_BIN/xdg-open"; \
	chmod +x "$$FAKE_BIN/open" "$$FAKE_BIN/xdg-open"; \
	printf 'PNG' > "$$TMP/img10.png"; \
	printf 'PNG' > "$$TMP/img2.png"; \
	head -c 2560 /dev/zero > "$$TMP/IMG1.JPG"; \
	printf 'WEBP' > "$$TMP/alpha.webp"; \
	PATH="$$FAKE_BIN:$$PATH" NAUTILUS_SCRIPT_SELECTED_FILE_PATHS="$$TMP" ./scroller; \
	test -f "$$TMP/.scroller_view.html"; \
	echo "COBOL smoke test passed!"

clean:
	rm -f scroller
