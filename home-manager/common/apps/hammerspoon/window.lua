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

local function handleKey(event)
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
end

local function startTap()
  if windowManagementTap then
    windowManagementTap:stop()
  end
  windowManagementTap = hs.eventtap.new({ hs.eventtap.event.types.keyDown }, handleKey):start()
end

startTap()

local seconds = 0
grabberTimer = hs.timer.doEvery(1, function()
  seconds = seconds + 1
  local enabled = windowManagementTap and windowManagementTap:isEnabled()
  -- Accessibility is granted and Karabiner finishes grabbing after this process starts.
  if not enabled or seconds == 8 or seconds == 15 then
    startTap()
    enabled = windowManagementTap and windowManagementTap:isEnabled()
  end
  if (seconds >= 15 and enabled) or seconds >= 30 then
    grabberTimer:stop()
  end
end)
