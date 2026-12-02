local module = {}

function module.apply_to_config(config, wezterm)
  local config_home = os.getenv('HOME') .. '/.config/wezterm'

  config.window_background_opacity = 0.9
  @blurConfig@

  config.background = {
    {
      source = { File = config_home .. '/assets/plus-pattern.png' },
      repeat_x = 'Repeat',
      repeat_y = 'Repeat',
      width = 398,
      height = 398,
    },
  }
end

return module
