for code = string.byte('a'), string.byte('z') do
  table.insert(config.keys, {
    key = string.char(code),
    mods = 'SUPER',
    action = act.SendString(string.format('\x1b[%d;3u', code)),
  })
end
