hs.autoLaunch(true)

require("window")

local function resyncCapsLockLed()
  if not hs.hid.capslock.get() then
    hs.hid.capslock.set(true)
    hs.hid.capslock.set(false)
  end
end

capsLockWakeWatcher = hs.caffeinate.watcher.new(function(event)
  if event == hs.caffeinate.watcher.systemDidWake then
    capsLockWakeTimer = hs.timer.doAfter(3, resyncCapsLockLed)
  end
end)
capsLockWakeWatcher:start()
