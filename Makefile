STYLUA ?= stylua

.PHONY: format format-check ci

format:
	$(STYLUA) lua

format-check:
	$(STYLUA) --check lua

ci: format-check
