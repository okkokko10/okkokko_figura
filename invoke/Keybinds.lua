
require"invoke.Triggers"


local GenericKeybinds = {}

GenericKeybinds.g = keybinds:newKeybind("generic keybind 1","key.keyboard.g",true)

Invoke.registerPlayerTracked("keybind.g",function (plr)
    if plr == player then
        return GenericKeybinds.g:isPressed()
    end
    return false
end)
GenericKeybinds.h = keybinds:newKeybind("generic keybind 1","key.keyboard.h",true)

Invoke.registerPlayerTracked("keybind.h",function (plr)
    if plr == player then
        return GenericKeybinds.h:isPressed()
    end
    return false
end)

return GenericKeybinds