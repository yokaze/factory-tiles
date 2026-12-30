SHELL := /bin/bash
PYTHON := python3
ROBOTO_URL := https://github.com/googlefonts/roboto-3-classic/releases/download/v3.015/Roboto_v3.015.zip

MOD_NAME := factory-tiles
MOD_VERSION := $(shell cat info.json | jq -r .version)
ARCHIVE_NAME := $(MOD_NAME)_$(MOD_VERSION)

.PHONY: setup
setup: docs/fonts/Roboto-Regular.ttf
	aqua i

docs/fonts/Roboto-Regular.ttf:
	mkdir -p "$(@D)"
	@set -e; \
	tmp=$$(mktemp -d); \
	trap 'rm -f "$${tmp}/Roboto.zip" "$${tmp}/$(@F)"; rmdir "$${tmp}"' EXIT; \
	curl -fL --retry 3 -o "$${tmp}/Roboto.zip" "$(ROBOTO_URL)"; \
	unzip -p "$${tmp}/Roboto.zip" "hinted/static/$(@F)" > "$${tmp}/$(@F)"; \
	test -s "$${tmp}/$(@F)"; \
	mv "$${tmp}/$(@F)" "$@"

.PHONY: clean
clean:
	rm -rf bin

.PHONY: gallery
gallery:
	$(PYTHON) floor_gallery.py

.PHONY: format
format:
	stylua data.lua tiles.lua

.PHONY: files
files:
	@comm -23 <(git ls-files | sort) <(cat package.ignore | sort)

.PHONY: package
package: clean format
	mkdir -p bin/$(ARCHIVE_NAME)
	rsync -v --files-from=<(make files) . bin/$(ARCHIVE_NAME)
	cd bin; zip -r $(ARCHIVE_NAME).zip $(ARCHIVE_NAME)
	@echo
	zipinfo bin/$(ARCHIVE_NAME).zip

.PHONY: install
install: package
	cp bin/$(ARCHIVE_NAME).zip $${HOME}'/Library/Application Support/factorio/mods'/$(ARCHIVE_NAME).zip
