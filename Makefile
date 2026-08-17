SHELL := /bin/bash

.PHONY: help format lint test check build calctl clean

help:
	@printf "%s\n" \
		"make format  - swift format in-place" \
		"make lint    - Swift and shell lint" \
		"make test    - sync version + swift test (coverage enabled)" \
		"make check   - lint + test + coverage gate" \
		"make build   - release build into bin/ (codesigned)" \
		"make calctl  - clean rebuild + run debug binary (ARGS=...)" \
		"make clean   - swift package clean"

format:
	swift format --in-place --recursive Sources Tests

lint:
	swift format lint --recursive Sources Tests
	swiftlint --strict
	shellcheck -x scripts/*.sh

test:
	scripts/generate-version.sh
	swift test --enable-code-coverage

check:
	$(MAKE) lint
	$(MAKE) test
	scripts/check-coverage.sh

build:
	scripts/generate-version.sh
	mkdir -p bin
	swift build -c release --product calctl
	cp .build/release/calctl bin/calctl
	codesign --force --sign - --identifier com.jdharmon.calctl bin/calctl

calctl:
	scripts/generate-version.sh
	swift package clean
	swift build -c debug --product calctl
	./.build/debug/calctl $(ARGS)

clean:
	swift package clean
