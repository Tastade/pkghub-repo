SHELL := /usr/bin/env bash

.PHONY: all packages repo site test clean serve lint

all: ## Build packages, archive metadata and the landing page
	scripts/build-all.sh

packages: ## Build the .deb files into dist/pool
	scripts/build-deb.sh

repo: ## Regenerate Packages/Release (requires an existing pool)
	scripts/build-repo.sh

site: ## Render index.html, install.sh and pkghub-repo-latest.deb
	scripts/build-site.sh

test: ## Build and validate the archive with a throw-away apt instance
	scripts/test-local.sh

serve: all ## Serve the archive on http://localhost:8080 for manual testing
	python3 -m http.server 8080 --directory dist

lint: ## Shell syntax / shellcheck pass over the scripts and package files
	scripts/lint.sh

clean: ## Remove build artefacts
	rm -rf dist .build
