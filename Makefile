# balsa: for people who cloned this repo. No Python here, just Lua.
# Everything also runs without make:
#   luajit balsa_eg.lua --all                         # tests
#   luajit balsa_eg.lua -d data/diabetes.csv --run    # one line per fold
# balsa.lua and balsa_eg.lua come from balsa-dev's `make package`.
SHELL := bash
.SILENT:

LUA  ?= $(shell command -v luajit || command -v lua)
Moot ?= $(HOME)/gits/moot
MootAt := 49fcd78d00926eaa694a090379cd40c9642bf1bf
Demo ?= data/diabetes.csv

.PHONY: help push install test demo data rock publish

help: ## show this help
	grep -E '^[a-z.]+:.*##' Makefile | sed 's/:.*## /\t/'

msg ?= saving

push: ## git add everything, commit (msg="..."), push
	git add . && { git commit -m "$(msg)" || true; } && git push

install: ## lua + luajit if missing (brew on Mac, apt on Linux/WSL), then test
	for p in luajit lua; do \
	  command -v $$p >/dev/null && { echo "have $$p"; continue; }; \
	  if command -v brew >/dev/null; then brew install $$p; \
	  elif command -v apt-get >/dev/null; then \
	    sudo apt-get install -y $$([ $$p = lua ] && echo lua5.4 || echo luajit); \
	  else echo "no brew or apt: install $$p by hand"; exit 1; fi; done
	$(MAKE) test

test: ## run balsa's tests (non-zero exit on any fail)
	[ -n "$(LUA)" ] || { echo "no lua: make install"; exit 1; }
	$(LUA) balsa_eg.lua --all

demo: ## 1 tree and 30 trees, 5x2 cross-val on Demo=file.csv, mean auc
	$(LUA) balsa_eg.lua -d $(Demo) --run | awk '\
	  {n[$$1]++; v[$$1]+=$$7; s[$$1]+=$$8; m=$$6} \
	  END {for (k in n) printf "%-8s %s %6.2f  %.3fs/fold  (%d folds)\n", \
	         k, m, v[k]/n[k], s[k]/n[k], n[k]}' | sort

data: ## hundreds more csvs: moot, at a pinned commit, into Moot=
	[ -d $(Moot)/.git ] && { echo "have $(Moot)"; exit 0; }; \
	mkdir -p $(Moot) && cd $(Moot) && git init -q && \
	  git remote add origin https://github.com/timm/moot && \
	  git fetch -q --depth 1 origin $(MootAt) && \
	  git checkout -q FETCH_HEAD && echo "moot $(MootAt) in $(Moot)"

Ver ?= 0.1

rock: ## lint the rockspecs, install balsa as a rock (--local), require it
	for f in rockspecs/*.rockspec; do luarocks lint $$f || exit 1; done
	luarocks make --local rockspecs/balsa-scm-1.rockspec >/dev/null
	cd /tmp && eval "$$(luarocks path)" && \
	  $(LUA) -e 'require "balsa"; require "balsa_eg"; print("rock ok")'

publish: rock ## tag v$(Ver), push the tag, upload (needs LUAROCKS_KEY)
	[ -n "$$LUAROCKS_KEY" ] || { echo "set LUAROCKS_KEY (luarocks.org > settings > API keys)"; exit 1; }
	[ -f rockspecs/balsa-$(Ver)-1.rockspec ] || { echo "no rockspecs/balsa-$(Ver)-1.rockspec"; exit 1; }
	git diff --quiet || { echo "commit first"; exit 1; }
	git tag v$(Ver) && git push origin v$(Ver)
	luarocks upload rockspecs/balsa-$(Ver)-1.rockspec --api-key=$$LUAROCKS_KEY
