


Utils.item = {}


--- not working
function Utils.item.newItem(id,tag)
    local lines = {}
    for key, value in pairs(tag) do
        if string.find(key,":",nil,true) then
            lines[#lines+1] = key .. "=" .. toJson(value)
        end
    end
    log(lines)
    return world.newItem(id .. "[" .. table.concat(lines, "][") .. "]")

end


local item_creator_part = models:newPart("itemCreatorEntity"):remove()
local item_creator_entity = item_creator_part:newEntity("entity")

function Utils.item.throughEntity_start(itemStackTable)
    if type(itemStackTable) ~= "string" then
        itemStackTable = toJson(itemStackTable)
    end
    item_creator_entity:setNbt("minecraft:armor_stand",'{"HandItems":['.. itemStackTable .. ']}')
end

function Utils.item.throughEntity_first(itemStackTable)
    return pcall(Utils.item.throughEntity_start,itemStackTable)
end
function Utils.item.throughEntity_second()
    local ent = item_creator_entity:asEntity()
    if ent then
        local it = ent:getItem(1)
        if it and it.id ~= "minecraft:air" then
            return it
        end
    end
end


function Utils.item.validate_item(itemStackTable)
    if type(itemStackTable) ~= "string" then
        itemStackTable = toJson(itemStackTable)
    end
    local a = '{"pages":[[{"icon":'.. itemStackTable ..',"text":"x","item_amount":0,"checked":0}]],"type":"written","previously_opened_page":0,"read_only":0}'
    local we =('create:clipboard[create:clipboard_content=' .. a .. ']')
    return pcall(world.newItem,we)
end

-- log(Utils.item.validate_item("{}"))

---incredibly scuffed way to turn the form items come in when inside `:getNbt().Inventory` (such as `{id="minecraft:grass_block", count=1}`) into a Figura ItemStack
---@param itemStackTable table|string of form `{id="minecraft:grass_block", count=1}` or `'{"id":"minecraft:grass_block","count":1}'`
---@return ItemStack?
---@return nil|string setNbt_error
function Utils.item.throughEntity(itemStackTable)
    local s, r = Utils.item.throughEntity_first(itemStackTable)
    if not s then return nil, r end
    return Utils.item.throughEntity_second()
end

-- Utils.item.throughEntity_start("{e:2}")