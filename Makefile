APP_NAME := Ogmo Editor (Plus)
SRC := dist/mac-arm64/$(APP_NAME).app
DEST := /Applications/$(APP_NAME).app

.PHONY: deploy build package install check-not-running

# Build Ogmo from source, package the .app, and replace the copy in /Applications.
deploy: package install

# Compile the Haxe sources and assets into bin/.
build:
	npm run build

# Package bin/ into a Mac .app under dist/ (no .dmg or .zip, which are slower to make).
# Run the local electron-builder directly, not through npx: under npx (on Node 16's npm)
# its "install production dependencies" step becomes `npm exec install` and fails.
package: build
	./node_modules/.bin/electron-builder --config electron-builder.json --dir

# Replace the installed app with the one in dist/.
install: check-not-running
	@test -d "$(SRC)" || { echo "No built app at $(SRC). Run 'make deploy' to build and install."; exit 1; }
	@echo "Installing $(APP_NAME) to /Applications..."
	rm -rf "$(DEST)"
	cp -R "$(SRC)" "$(DEST)"
	@echo "Done."

# Replacing the app while it's open could lose unsaved work, so stop if it's running.
check-not-running:
	@if ps -axo comm= | grep -qF "$(DEST)/Contents/MacOS/"; then \
		echo "$(APP_NAME) is running. Quit it (saving your work) and run make again."; \
		exit 1; \
	fi
