ACTIONLINT_VERSION := 1.7.7
ACTIONLINT_SHA256  := 887c35a8d8d8f6a58c4de31cffe29e4a0c47dc7cd6f0a881ad52e6b6a60a83ad
ACTIONLINT_BIN     := $(HOME)/.local/bin/actionlint

.PHONY: all validate test

all: validate test

validate: $(ACTIONLINT_BIN)
	$(ACTIONLINT_BIN)
	shellcheck scripts/gen-release-notes.sh

test:
	bash tests/test-gen-release-notes.sh

$(ACTIONLINT_BIN):
	@mkdir -p "$(HOME)/.local/bin"
	curl -fsSL \
	  "https://github.com/rhysd/actionlint/releases/download/v$(ACTIONLINT_VERSION)/actionlint_$(ACTIONLINT_VERSION)_linux_amd64.tar.gz" \
	  -o /tmp/actionlint.tar.gz
	echo "$(ACTIONLINT_SHA256)  /tmp/actionlint.tar.gz" | sha256sum --check -
	tar -xzf /tmp/actionlint.tar.gz -C /tmp actionlint
	install -m 755 /tmp/actionlint "$(ACTIONLINT_BIN)"
