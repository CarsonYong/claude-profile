PREFIX ?= /usr/local

check-deps:
	@command -v claude >/dev/null 2>&1 || { echo "Error: claude CLI is required but not found. Install it from https://docs.anthropic.com/en/docs/claude-code"; exit 1; }
	@command -v python3 >/dev/null 2>&1 || { echo "Error: python3 is required but not found."; exit 1; }
	@command -v direnv >/dev/null 2>&1 || { echo "Error: direnv is required but not found. Install it with: brew install direnv"; exit 1; }

install: check-deps
	install -d $(PREFIX)/bin
	install -m 755 bin/claude-profile $(PREFIX)/bin/claude-profile
	install -d $(PREFIX)/share/bash-completion/completions
	install -m 644 completions/claude-profile.bash $(PREFIX)/share/bash-completion/completions/claude-profile
	install -d $(PREFIX)/share/zsh/site-functions
	install -m 644 completions/_claude-profile $(PREFIX)/share/zsh/site-functions/_claude-profile

uninstall:
	rm -f $(PREFIX)/bin/claude-profile
	rm -f $(PREFIX)/share/bash-completion/completions/claude-profile
	rm -f $(PREFIX)/share/zsh/site-functions/_claude-profile

.PHONY: check-deps install uninstall
