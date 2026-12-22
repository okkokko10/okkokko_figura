
---@class LuaJavaAPI
---@ field bindClass function
---@ field createProxy function
---@ field loadLib function
---@ field newInstance function
---@ field new function

if not host:isHost() then return end

if not _G.luajava then return end

---@type LuaJavaAPI
local luajava = _G.luajava
--- removed for other files, just in case
---@diagnostic disable-next-line: lowercase-global
_G.luajava = nil


-- if true then return end





local paths = {
    clipboard  = "com.simibubi.create.content.equipment.clipboard",
    clipboard_packet  = "com.simibubi.create.content.equipment.clipboard.ClipboardEditPacket",
    CatnipServices = "net.createmod.catnip.platform.CatnipServices",
    LocalPlayer = "net.minecraft.client.player.LocalPlayer",
    minecraft = "net.minecraft.client.Minecraft",
    AllDataComponents = "com.simibubi.create.AllDataComponents",
    ItemStack = "net.minecraft.world.item.ItemStack",
}
local figura = {
    ItemStackAPI = "org.figuramc.figura.lua.api.world.ItemStackAPI",
}
paths.clipboard_content = paths.clipboard .. ".ClipboardContent"
paths.clipboard_packet = paths.clipboard .. ".ClipboardEditPacket"


-- local AllDataComponents = "com.simibubi.create.AllDataComponents";


--[[
```java

import net.createmod.catnip.platform.CatnipServices;

CatnipServices.NETWORK.sendToServer(new ClipboardEditPacket(targetSlot, toSend, targetedBlock));


-- hm, it's called "hotbarSlot", but it doesn't have to be in the hotbar. it's just an input to .getItem()
public record ClipboardEditPacket(int hotbarSlot, @Nullable ClipboardContent clipboardContent,
								  @Nullable BlockPos targetedBlock) implements ServerboundPacketPayload { 
}


public record ClipboardContent(ClipboardType type, List<List<ClipboardEntry>> pages, boolean readOnly,
							   int previouslyOpenedPage, Optional<CompoundTag> copiedValues) {
}

```
]]
local function try_sendClipboardEditPacket()
    
    local CL = luajava.newInstance(paths.clipboard_content)
    local EMPTY = CL.EMPTY
    -- log(CL.EMPTY)

    local CatnipServices = luajava.newInstance(paths.CatnipServices)
    local network =CatnipServices.NETWORK
    log(CatnipServices,network,network.sendToServer)
    local packet = luajava.newInstance(paths.clipboard_packet,1,EMPTY)
    log(packet)

    if false then
    
        log(network:sendToServer(packet))
    end    
end

local function sendClipboardEditPacket(targetSlot,clipboard_content)
    assert(type(targetSlot) == "number")
    local packet = luajava.newInstance(paths.clipboard_packet,targetSlot,clipboard_content)
    local network =luajava.bindClass(paths.CatnipServices).NETWORK
    network:sendToServer(packet)
end




local function first_try()
    
    local CL = luajava.newInstance("com.simibubi.create.content.equipment.clipboard.ClipboardContent")
    local BindClass = luajava.bindClass("com.simibubi.create.content.equipment.clipboard.ClipboardContent")
    -- log(BindClass.new())
    -- log (
    --     luajava.new(BindClass)
    -- )
    -- log(CL)
    -- log(luajava.newInstance("com.simibubi.create.content.equipment.clipboard.ClipboardContent"))


    if false then
        
        log(CL)
        log(CL.readOnly)
        log(CL:readOnly())
        local CL2 = (CL:setReadOnly(true))
        -- interesting, it doesn't mutate.
        log(CL)
        log(CL2)
    end
    -- local w = luajava.createProxy(paths.clipboard_content)
    -- local w = luajava.createProxy(BindClass)
    -- log(w)

    -- --- NoSuchMethodException
    -- local l = luajava.loadLib(paths.clipboard_content,"setReadOnly")
    -- log(l)



end

local function get_mc()
    return luajava.bindClass(paths.minecraft):getInstance()
end



local function try_player()

    ----- local mc = luajava.newInstance(paths.minecraft) -- crashes game
    
    -- -- nil
    -- local mc = luajava.loadLib(paths.minecraft,"getInstance")
    -- log("mc",mc)

    local mc_class = luajava.bindClass(paths.minecraft)

    log(mc_class)
    -- error: Can not get net.minecraft.client.player.LocalPlayer field
    -- log(mc.player)
    local mc = mc_class:getInstance()
    log("mc",mc)
    local pl = mc.player
    log("pl",pl)

    -- log(luajava.createProxy(paths.minecraft,{}))
    -- log(luajava.createProxy("net.minecraft.client.player.LocalPlayer",{}))
    
    -- local pl = luajava.bindClass("net.minecraft.client.player.LocalPlayer")
    -- log(pl)
    -- log(luajava.new(pl))

    -- log(pl)
    -- log(pl:canInteractWithBlock())
    local inventory = pl:getInventory()
    log("inventory",inventory)

    local slot = 0

    local item = inventory:getItem(slot)
    log(item)
    log(item.get)
    
    local AllDataComponents = luajava.bindClass(paths.AllDataComponents)
    -- log(AllDataComponents)
    -- log(AllDataComponents.CLIPBOARD_CONTENT)
    local content = item:get(AllDataComponents.CLIPBOARD_CONTENT)
    log(content)
    if content then
        log(content:pages())
        log(content:setReadOnly(true))
        log(content)
        -- sendClipboardEditPacket(slot,content:setReadOnly(false))
    end
end

local Class = luajava.bindClass("java.lang.Class")
local Object = luajava.bindClass("java.lang.Object")

-- luajava.bindClass("java.lang.Class").getDeclaredField(luajava.bindClass("org.figuramc.figura.lua.api.world.ItemStackAPI"),"itemStack",myItem)

local function field_get(class,fieldname,instance)
    local field = Class.getDeclaredField(class,fieldname)
    return field:get(instance)
end

local function try_accessing()
    local mc = get_mc()
    log("mc",mc)
    local mc_class = luajava.bindClass(paths.minecraft)
    -- log(mc_class.player) -- field on class error
    -- log(mc_class.getDeclaredField) -- nil
    local Class = mc_class:getClass() -- class java.lang.Class
    -- local Class2 = luajava.bindClass("java.lang.Class")
    -- log(Class,Class2,Class == Class2) -- true
    local field_player = Class.getDeclaredField(mc_class,"player") -- public net.minecraft.client.player.LocalPlayer net.minecraft.client.Minecraft.player  
    local pl = mc.player
    -- log(pl:getClass()) -- ...LocalPlayer
    -- log(pl:getClass().getDeclaredField) -- nil
    
    -- log(field_player:get(mc) == mc.player) -- true


    local LocalPlayer = luajava.bindClass(paths.LocalPlayer)
    -- local inventory = pl:getInventory()
    -- log("LocalPlayer",LocalPlayer)
    -- log("player",pl)
    -- log(inventory)
    -- log(LocalPlayer.getInventory(pl)) -- works
end

local function log_fields (class)

    local text = {}
    local fields = Class.getDeclaredFields(class)
    log(fields)
    text[#text+1] = tostring(fields)
    for i = 1, #fields do
        logJson(fields[i],"\n")
        text[#text+1] = tostring(fields[i])
    end
    return table.concat(text,"\n")
end
local function log_methods(class)
    local text = {}
    local methods = Class.getDeclaredMethods(class)
    log(methods)
    text[#text+1] = tostring(methods)
    for i = 1, #methods do
        logJson(methods[i],"\n")
        text[#text+1] = tostring(methods[i])
    end
    return table.concat(text,"\n")
end
local function copy_log_fields (class)

    local text = {}
    local fields = Class.getDeclaredFields(class)
    text[#text+1] = tostring(class)
    text[#text+1] = tostring(fields)
    for i = 1, #fields do
        text[#text+1] = tostring(fields[i])
    end
    host:setClipboard(table.concat(text,"\n"))
end
local function copy_log_methods(class)
    local text = {}
    local methods = Class.getDeclaredMethods(class)
    text[#text+1] = tostring(class)
    text[#text+1] = tostring(methods)
    for i = 1, #methods do
        text[#text+1] = tostring(methods[i])
    end
    log("copied", methods)
    host:setClipboard(table.concat(text,"\n"))
end
local function copy_log_fields_methods(class)
    local text = {}
    text[#text+1] = tostring(class)
    local methods = Class.getDeclaredMethods(class)
    text[#text+1] = ""
    text[#text+1] = tostring(methods)
    for i = 1, #methods do
        text[#text+1] = tostring(methods[i])
    end
    local fields = Class.getDeclaredFields(class)
    text[#text+1] = ""
    text[#text+1] = tostring(fields)
    for i = 1, #fields do
        text[#text+1] = tostring(fields[i])
    end
    log("copied", class)
    host:setClipboard(table.concat(text,"\n"))
end

---@class javaThing
---@field [unknown] unknown

---@class net.minecraft.core.component.DataComponentType : javaThing
---@class net.minecraft.world.item.ItemStack : javaThing

---@type {[string]: net.minecraft.core.component.DataComponentType}
local AllDataComponents = luajava.bindClass(paths.AllDataComponents)


local function try_fields()
    -- copy_log_fields_methods(AllDataComponents)
end

local ItemStackAPI = luajava.bindClass(figura.ItemStackAPI)


---comment
---@param itemStackAPI ItemStack
---@return net.minecraft.world.item.ItemStack
local function get_itemStack(itemStackAPI)
    return field_get(ItemStackAPI,"itemStack",itemStackAPI)
end

---comment
---@param source net.minecraft.world.item.ItemStack
---@param destination net.minecraft.world.item.ItemStack
---@param component net.minecraft.core.component.DataComponentType
local function locally_transfer_item_component(source,destination,component)
    destination:set(component,source:get(component))
end

---additionally returns if the destination was originally different
---@param source net.minecraft.world.item.ItemStack
---@param destination net.minecraft.world.item.ItemStack
---@param component net.minecraft.core.component.DataComponentType
local function locally_transfer_item_component_compare(source,destination,component)
    local sc = source:get(component)
    local dc = destination:get(component)
    local e = sc and sc:equals(dc)
    -- log(e,sc,dc)

    destination:set(component,sc)
    if e then
        return false
    else
        return true
    end
end


local function try_local_item_change()
    
    -- log(AllDataComponents)
    -- log(AllDataComponents.CLIPBOARD_CONTENT)
    -- log(AllDataComponents.CLIPBOARD_CONTENT:getClass())

    
    local offhand = host:getSlot("weapon.offhand")
    local mainhand = host:getSlot("weapon.mainhand")
    log(offhand)
    if offhand and mainhand and offhand.id == "create:clipboard" and mainhand.id == "create:clipboard" then
        -- get_itemStack
        local s_offhand = get_itemStack(offhand)
        local s_mainhand = get_itemStack(mainhand)
        locally_transfer_item_component(s_offhand,s_mainhand,AllDataComponents.CLIPBOARD_CONTENT)
        log("transfered data locally")
    end
    -- local content = item:get(AllDataComponents.CLIPBOARD_CONTENT)
end


--- todo: transfer clipboards from elsewhere, like the host:getClipboard

Extra = {}

---returns true if the clipboard changed
---@param sourceClipboard ItemStack
---@param destinationClipboard ItemStack
function Extra.transfer_clipboard_content_locally(sourceClipboard,destinationClipboard)

    if type(sourceClipboard) == "ItemStack" 
        and type(destinationClipboard) == "ItemStack"
        and sourceClipboard.id == "create:clipboard"
        and destinationClipboard.id == "create:clipboard"  
    then
        local s = get_itemStack(sourceClipboard)
        local d = get_itemStack(destinationClipboard)
        return locally_transfer_item_component_compare(s,d,AllDataComponents.CLIPBOARD_CONTENT)
    else
        return nil

    end
end

---comment
---@param slot integer
---@param clipboard ItemStack
function Extra.sendClipboardEditPacket(slot,clipboard)

    assert(type(clipboard) == "ItemStack" and clipboard.id == "create:clipboard")

    local itemStack = get_itemStack(clipboard)
    local clipboard_data = itemStack:get(AllDataComponents.CLIPBOARD_CONTENT)

    sendClipboardEditPacket(slot,clipboard_data)
    -- logJson("packet sent","\n")
    
end



local function try_clipboard()


    local pl = get_mc().player
    
end

local function try_figura()
    local str = "org.figuramc.figura.lua.api.world.ItemStackAPI"
    local ItemStackAPI = luajava.bindClass(str)
    -- log(ItemStackAPI) -- ...ItemStackAPI
    local grass = world.newItem("minecraft:grass_block")
    -- log(ItemStackAPI.getCount(grass)) -- 1
    -- log(ItemStackAPI.itemStack) -- Can not get final ...ItemStack field ...ItemStackAPI.itemStack on java.lang.Class
    -- log(luajava.createProxy(str,{})) -- ...ItemStackAPI is not an interface

    -- log(luajava.loadLib(str,"itemStack",grass)) -- NoSuchMethodException

    
    local ItemStack = luajava.bindClass("net.minecraft.world.item.ItemStack")
    log(ItemStack)
    log(ItemStack.EMPTY)
    local itemStackAPI = ItemStackAPI.new(ItemStack.EMPTY)
    log(itemStackAPI)
    log(itemStackAPI.itemStack) -- successfully returns, unlike a ItemStackAPI
    
    log(field_get(ItemStackAPI,"itemStack",grass)) --- 1 minecraft:grass_block -- works correctly.
end



local function main()
    printJson("\n","--.","\n")
    -- first_try()
    -- try_sendClipboardEditPacket()

    -- try_figura()
    -- try_accessing()
    -- try_local_item_change()
    -- try_fields()
end




-- if host:isHost() then
--     events.ENTITY_INIT:register(main)
-- end
