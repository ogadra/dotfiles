hs.window.animationDuration = 0

local function withFocusedWindow(action)
  return function()
    local win = hs.window.focusedWindow()
    if win then
      action(win)
    end
  end
end

local function moveToUnit(unit)
  return withFocusedWindow(function(win)
    win:moveToUnit(unit)
  end)
end

local actions = {
  [hs.keycodes.map["left"]] = moveToUnit(hs.layout.left50),
  [hs.keycodes.map["right"]] = moveToUnit(hs.layout.right50),
  [hs.keycodes.map["up"]] = moveToUnit(hs.layout.maximized),
}

local shiftActions = {
  [hs.keycodes.map["left"]] = withFocusedWindow(function(win)
    win:moveToScreen(win:screen():next(), false, true)
  end),
  [hs.keycodes.map["right"]] = withFocusedWindow(function(win)
    win:moveToScreen(win:screen():previous(), false, true)
  end),
}

-- Carbon hotkeys miss the keyboard Karabiner creates after Hammerspoon launches.
windowManagementTap = hs.eventtap.new({ hs.eventtap.event.types.keyDown }, function(event)
  if event:getProperty(hs.eventtap.event.properties.keyboardEventAutorepeat) == 1 then
    return false
  end
  local flags = event:getFlags()
  if not flags.alt or flags.cmd or flags.ctrl then
    return false
  end
  local action = (flags.shift and shiftActions or actions)[event:getKeyCode()]
  if not action then
    return false
  end
  action()
  return true
end):start()
