ACTIONLINT_VERSION := 1.7.7
ACTIONLINT_SHA256  := 023070a287cd8cccd71515fedc843f1985bf96c436b7effaecce67290e7e0757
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
