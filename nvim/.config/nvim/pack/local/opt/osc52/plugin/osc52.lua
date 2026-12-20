-- Sourced via `packadd osc52`: initialize built-in OSC 52 integration for Rex and SSH.
local osc52 = require("osc52")

if not osc52.initialized then
	osc52.setup()
end
