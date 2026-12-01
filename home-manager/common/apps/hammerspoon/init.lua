hs.autoLaunch(true)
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

hs.hotkey.bind({ "alt" }, "left", moveToUnit(hs.layout.left50))
hs.hotkey.bind({ "alt" }, "right", moveToUnit(hs.layout.right50))
hs.hotkey.bind({ "alt" }, "up", moveToUnit(hs.layout.maximized))

hs.hotkey.bind({ "alt", "shift" }, "left", withFocusedWindow(function(win)
  win:moveToScreen(win:screen():next(), false, true)
end))
hs.hotkey.bind({ "alt", "shift" }, "right", withFocusedWindow(function(win)
  win:moveToScreen(win:screen():previous(), false, true)
end))
