local module = {}

-- One width for both states: changing it reflows every cell the moment focus moves
local border_width = '6px'
local unfocused_border = '#3a3a3a'
local unfocused_opacity = 0.85

-- herdr's chrome is truecolor, so only an HSB pass hazes it like the palette swap does
local unfocused_hsb = { saturation = 0.7, brightness = 0.8 }

local unfocused_colors = {
  foreground = '@orange@',
  background = '#000000',
  cursor_bg = '@orange@',
  cursor_fg = '@deepBlack@',
  selection_bg = '@orange@',
  selection_fg = '@deepBlack@',
  ansi = {
    '@black@',
    '@red@',
    '@green@',
    '@orange@',
    '@blue@',
    '@purple@',
    '@teal@',
    '#a6a6a6',
  },
  brights = {
    '#3a3a3a',
    '#dd6a55',
    '#55d469',
    '#e6b65c',
    '#826eef',
    '#d65ce6',
    '#55b9ca',
    '#cacaca',
  },
  indexed = {
    [16] = '@orange@',
    [17] = '@black@',
    [18] = '@deepBlack@',
    [19] = '@dimOrange@',
    [20] = '#0c3a13',
    [21] = '#4a1910',
    [22] = '#1a6a26',
    [23] = '#8a2b1a',
    [24] = '#bb784c',
    [25] = '#d59266',
    [26] = '#de762c',
    [27] = '#d06620',
    [28] = '#d1de21',
    [29] = '#ab5969',
  },
  tab_bar = {
    background = '@orange@',
    active_tab = {
      bg_color = '@black@',
      fg_color = '@orange@',
    },
    inactive_tab = {
      bg_color = '@deepBlack@',
      fg_color = '@dimOrange@',
    },
    inactive_tab_hover = {
      bg_color = '@dimOrange@',
      fg_color = '@white@',
    },
  },
}

function module.apply_to_config(config, wezterm)
  local color = require 'color'
  local p = color.palette

  local function frame(border_color)
    return {
      inactive_titlebar_bg = "none",
      active_titlebar_bg = "none",
      font = wezterm.font('JetBrainsMono Nerd Font Mono'),
      font_size = 12.0,
      border_left_width = border_width,
      border_right_width = border_width,
      border_top_height = border_width,
      border_bottom_height = border_width,
      border_left_color = border_color,
      border_right_color = border_color,
      border_top_color = border_color,
      border_bottom_color = border_color,
    }
  end

  config.window_frame = frame(p.orange)

  -- Copies a color table with every occurrence of one color swapped, so the SSH palettes track the base ones instead of listing each slot again
  local function swap_color(colors, from, to)
    local swapped = {}
    for key, value in pairs(colors) do
      if type(value) == 'table' then
        swapped[key] = swap_color(value, from, to)
      elseif value == from then
        swapped[key] = to
      else
        swapped[key] = value
      end
    end
    return swapped
  end

  local ssh_focused_colors = swap_color(config.colors, p.orange, p.red)
  local ssh_unfocused_colors = swap_color(unfocused_colors, '@orange@', '@red@')

  -- herdr (patches/sidebar-tabs.patch) sets herdr_ssh to "1" while the tab it shows runs ssh
  local function in_ssh(window)
    local pane = window:active_pane()
    return pane ~= nil and pane:get_user_vars().herdr_ssh == '1'
  end

  local function apply(window)
    local overrides = window:get_config_overrides() or {}
    local ssh = in_ssh(window)
    if window:is_focused() then
      overrides.window_frame = ssh and frame(p.red) or nil
      overrides.colors = ssh and ssh_focused_colors or nil
      overrides.window_background_opacity = nil
      overrides.foreground_text_hsb = nil
    else
      overrides.window_frame = frame(unfocused_border)
      overrides.colors = ssh and ssh_unfocused_colors or unfocused_colors
      overrides.window_background_opacity = unfocused_opacity
      overrides.foreground_text_hsb = unfocused_hsb
    end
    window:set_config_overrides(overrides)
  end

  wezterm.on('window-focus-changed', apply)

  wezterm.on('user-var-changed', function(window, pane, name, value)
    if name == 'herdr_ssh' then
      apply(window)
    end
  end)
end

return module
