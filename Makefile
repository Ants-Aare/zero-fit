NAME       := $(shell grep "^name" typst.toml | cut -d\" -f2)
VERSION    := $(shell grep "^version" typst.toml | cut -d\" -f2)
REPOSITORY := $(shell grep "^repository" typst.toml | cut -d\" -f2)
WASM    := src/zero-fit.wasm
BUILT   := plugin/target/wasm32-unknown-unknown/release/zero_fit_plugin.wasm
PACKAGE := $(NAME)/$(VERSION)

# where Typst looks for local packages
ifeq ($(shell uname),Darwin)
  TYPST_DATA ?= $(HOME)/Library/Application Support/typst
else
  TYPST_DATA ?= $(if $(XDG_DATA_HOME),$(XDG_DATA_HOME),$(HOME)/.local/share)/typst
endif
LOCAL := $(TYPST_DATA)/packages/local/$(NAME)/$(VERSION)

.PHONY: all wasm test test-rust test-typst test-fail manual module install bump-minor bump-patch set-version zero-calc fixtures clean

all: wasm

wasm: $(WASM)

$(WASM): $(wildcard plugin/src/*.rs) plugin/Cargo.toml plugin/Cargo.lock
	cd plugin && cargo build --release --target wasm32-unknown-unknown
	cp $(BUILT) $(WASM)
	@echo "wrote $(WASM) ($$(wc -c < $(WASM) | tr -d " ") bytes)"

test: test-rust test-typst test-fail

test-rust:
	cd plugin && cargo test --release

test-typst: $(WASM)
	tt run --no-fail-fast

test-fail: $(WASM)
	sh tests/fail.sh

manual:
	typst compile --root . docs/manual.typ docs/manual.pdf

# the package as it is submitted to Typst Universe, in ./zero-fit/<version>
module: manual
	rm -rf $(PACKAGE)
	mkdir -p $(PACKAGE)
	cp typst.toml LICENSE $(PACKAGE)/
	cp -R src $(PACKAGE)/src
	find $(PACKAGE) -name .DS_Store -delete
	# on Typst Universe the universe badge links to the repository instead
	awk '{gsub("https://typst.app/universe/package/$(NAME)", "$(REPOSITORY)");print}' README.md > $(PACKAGE)/README.md
	@echo "packaged $(NAME) $(VERSION) in $(PACKAGE)"

install: module
	rm -rf "$(LOCAL)"
	mkdir -p "$(LOCAL)"
	cp -R $(PACKAGE)/. "$(LOCAL)/"
	@echo "installed as @local/$(NAME):$(VERSION)"

# bump the version in typst.toml, the README (imports, badges, manual link) and
# the imports shown in the sources and the manual
bump-minor:
	@$(MAKE) --no-print-directory set-version NEW=$$(echo $(VERSION) | awk -F. '{printf "%d.%d.%d", $$1, $$2+1, 0}')

bump-patch:
	@$(MAKE) --no-print-directory set-version NEW=$$(echo $(VERSION) | awk -F. '{printf "%d.%d.%d", $$1, $$2, $$3+1}')

set-version:
	@test -n "$(NEW)" || (echo "usage: make set-version NEW=x.y.z" && false)
	@perl -pi -e 's/^version = .*/version = "$(NEW)"/' typst.toml
	@perl -pi -e 's{(\@preview/$(NAME):|$(NAME)/blob/|$(NAME)/|typst%20universe-v)\Q$(VERSION)\E}{$${1}$(NEW)}g' README.md
	@find src docs -name '*.typ' -not -path 'src/lib/*' -exec perl -pi -e 's/$(NAME):\d+\.\d+\.\d+/$(NAME):$(NEW)/g' {} +
	@echo "$(NAME) version bumped from $(VERSION) to $(NEW)"

zero-calc:
	test -d $(ZERO_CALC)/src || (echo "no zero-calc at $(ZERO_CALC), set ZERO_CALC=..." && false)
	rm -rf src/lib/zero-calc
	mkdir -p src/lib/zero-calc
	cp -R $(ZERO_CALC)/src $(ZERO_CALC)/typst.toml src/lib/zero-calc/
	if [ -f $(ZERO_CALC)/LICENSE ]; then cp $(ZERO_CALC)/LICENSE src/lib/zero-calc/; fi
	find src/lib/zero-calc -name .DS_Store -delete

fixtures:
	python3 tests/fixtures.py

clean:
	rm -rf $(NAME) plugin/target
