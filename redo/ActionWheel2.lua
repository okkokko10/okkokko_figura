
require"wheelCompass"

local mainPage = action_wheel:getCurrentPage()


local page = action_wheel:newPage()
action_wheel:setPage(page)


mainPage:newAction()
    :title("change page")
    :item("minecraft:grass_block")
    :hoverColor(0.9,0.9,0.9)
    :onLeftClick(function()
        action_wheel:setPage(page)
    end)


page:newAction()
    :title("change page")
    :item("minecraft:grass_block")
    :hoverColor(0.9,0.9,0.9)
    :onLeftClick(function()
        action_wheel:setPage(mainPage)
    end)


Keybind_ctrl = keybinds:newKeybind("ctrl","key.keyboard.left.control",true)

page:newAction()
    :title("Freecam \ntp     ^\noff  < > on\nswap v\n\n to player <<")
    :item("minecraft:glass_pane")
    :hoverColor(0.9,0.9,0.9)
    :onRightClick(function()
        Freecam.enable()
        -- pings.setFC(true)
    --   pings.setGizmo("cameraTracking",true)
    end)
    :onLeftClick(function()
        --- if ctrl is held, bring freecam to player.
        if Keybind_ctrl:isPressed() then
            Freecam.toPlayer()
        else
            Freecam.disable()
        end
    end)
    :onScroll(function (dir)
        Freecam.playerSwap(dir==1)
    end)

return page

--- 20495382 125 20687874