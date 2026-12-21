local wezterm = require 'wezterm'
local config = wezterm.config_builder()

-- config.window_decorations = "INTEGRATED_BUTTONS | RESIZE"
config.hide_tab_bar_if_only_one_tab = true

-- Use a flatter, less bulky tab bar
config.use_fancy_tab_bar = false

-- Fonts
config.enable_wayland = true -- font scaling
config.font = wezterm.font('Ubuntu Mono')
config.font_size = 16.0

-- Match tab bar background to your terminal background
config.colors = {
  tab_bar = {
  	background = 'none', -- or match your background hex
  },
}


function scheme_for_appearance(appearance)
    if appearance:find 'Dark' then
    	-- return 'modus-vivendi'
		return 'noctilux'
    else
    	return 'modus-operandi'
    end
end

wezterm.on('window-config-reloaded',
	function(window, pane)
    	local overrides = window:get_config_overrides() or {}
        local appearance = window:get_appearance()
        local scheme = scheme_for_appearance(appearance)
    	local colors = wezterm.get_builtin_color_schemes()[scheme]
	    if overrides.color_scheme ~= scheme then
	    	overrides.color_scheme = scheme
			window:set_config_overrides(overrides)
		end
end)

return config
