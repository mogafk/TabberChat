PATH := $(HOME)/.luarocks/bin:$(PATH)

.PHONY: lint
lint:
	luacheck .