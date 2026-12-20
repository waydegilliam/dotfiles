OXFMT_ARGS := --config oxfmt/.config/oxfmt/config.json . '!**/*.toml' '!mise/.config/mise/locks/**'
TAPLO_ARGS = git ls-files -z --cached --others --exclude-standard -- '*.toml' | xargs -0 taplo format --option column_width=120 $(1)
STYLUA_ARGS := --config-path stylua/.config/stylua/stylua.toml nvim rex

.PHONY: lint format

lint:
	oxfmt $(OXFMT_ARGS) --check
	$(call TAPLO_ARGS,--check)
	stylua $(STYLUA_ARGS) --check

format:
	oxfmt $(OXFMT_ARGS) --write
	$(call TAPLO_ARGS,)
	stylua $(STYLUA_ARGS)
