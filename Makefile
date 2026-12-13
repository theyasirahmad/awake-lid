.PHONY: help build test app install uninstall cleanup dmg notarize icon lint clean

help:
	@echo "make build      debug build (swift build)"
	@echo "make test       run unit tests"
	@echo "make app        build dist/AwakeLid.app (universal) + zip"
	@echo "make install    build and install to /Applications"
	@echo "make cleanup    remove old/duplicate AwakeLid copies"
	@echo "make dmg        build a drag-to-install disk image"
	@echo "make notarize   notarize a Developer ID build (see docs/RELEASING.md)"
	@echo "make uninstall  remove AwakeLid and restore stock sleep settings"
	@echo "make icon       regenerate the app icon (needs python3, cairocffi, pillow)"
	@echo "make lint       version consistency + shellcheck"

build:
	swift build

test:
	swift test

app:
	scripts/build-app.sh

install:
	scripts/install.sh

uninstall:
	scripts/uninstall.sh

cleanup:
	scripts/cleanup-duplicates.sh

dmg: app
	scripts/make-dmg.sh

notarize:
	scripts/notarize.sh

icon:
	python3 scripts/generate_icon.py

lint:
	scripts/check-version.sh
	@command -v shellcheck >/dev/null && shellcheck scripts/*.sh || echo "shellcheck not installed; skipped"

clean:
	rm -rf .build dist
