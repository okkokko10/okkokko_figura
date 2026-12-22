
--- manipulates create clipboard copied_values


--- changes clipboard behaviour: when a value is copied, it is added as a page, and when you turn to that page the value is loaded

--- a page has the behaviour: when the page is turned to, changes the value to the one

--- displays info prettily using the system used by schematicannon material lists.


--- todo: commands that cycle through a color



---@class ClipboardEffects
---@field slot Minecraft.slotID?
ClipboardEffects = {}

ClipboardEffects.utils = {}

ClipboardEffects.slot = "hotbar.0"

---@alias CreateClipboard.copied_values any


Utils.player = {}

---acts as player:getNbt() for now
---@return table
function Utils.player.getNbt()
    local r, s = pcall(player.getNbt,player)
    if r then
        return s
    else
        return {}
    end
end

---fails when called for non-host
---@return integer
function Utils.player.getSelectedHotbarSlot()
    return Utils.player.getNbt().SelectedItemSlot
end


---@return string?
function Utils.player.getSelectedHotbarSlot_string()
    local slt = Utils.player.getSelectedHotbarSlot()
    if slt then
        return "hotbar." .. tostring(slt)
    end
end


function ClipboardEffects:getSlotKey()
    return Utils.player.getSelectedHotbarSlot_string()
end

function ClipboardEffects:get()
    if not host:isHost() then return end
    local slotkey = self:getSlotKey()
    if not slotkey then
        return
    end
    local item = host:getSlot(slotkey)
    if item.id ~= "create:clipboard" then
        return
    end
    local content = item.tag["create:clipboard_content"]
    return content,slotkey--,item
    
end

function ClipboardEffects:createItem(content)
    local item2
    if type(content) == "ItemStack" then
        if not content.id == "create:clipboard" then return end
        return content
    else
        
        if type(content) ~= "string" then
            content = toJson(content)
        end
    
        local js2 = string.gsub(content,"%f[%\\]\\n","\n") -- returns newlines.
        -- log(js,js2)
        local str = ("create:clipboard" .. "[" .. "create:clipboard_content=" .. js2 .. "]")
        return world.newItem(str)
    end
end

---sets clipboard_content to tbl
---@param content table|string|ItemStack
function ClipboardEffects:set(content)
    
    local slotkey = self:getSlotKey()
    local item = self:createItem(content)
    host:setSlot(slotkey,item)
    return item
end


---comment
---@param fun fun(content:table):table
function ClipboardEffects:update(fun)
    local content, slotkey = self:get()
    if not content then return end
    ---@cast slotkey -?
    local tbl = fun(content)
    if tbl then
        ClipboardEffects:set(tbl)
    end
end
function ClipboardEffects:updateNothing()
    self:update(function(content)
        return content
    end)
end

function ChangeItem()
    local item = host:getSlot("weapon.mainhand")
    log((item:toStackString()))
    local newIt =world.newItem(item:toStackString())
    log(newIt)
    host:setSlot("hotbar.0",newIt)

    -- log(toJson(item.tag))
    -- log(item.tag)
    -- -- log(item:getTag())
    -- local item2 = world.newItem((item.id..(toJson(item.tag))))
    -- host:setSlot("hotbar.0",Utils.item.newItem(item.id,(host:getSlot("weapon.mainhand").tag)))
    -- return item2.tag
end


-- [lua] okkokko : create:clipboard[create:clipboard_content={copied_values:{Frequencies:{First:{count:1,id:"minecraft:light_gray_dye"},Last:{count:1,id:"create:rose_quartz_lamp"}}},pages:[[{checked:0b,icon:{},item_amount:0,text:"%icon= CV >>> get.Frequencies.First"},{checked:0b,icon:{},item_amount:0,text:">>>I(on.sneak) [f hello] WriteBelow"}]],previously_opened_page:0,read_only:0b,type:"written"},minecraft:max_stack_size=64,minecraft:lore=[],minecraft:enchantments={levels:{}},minecraft:repair_cost=0,minecraft:attribute_modifiers={modifiers:[]},minecraft:rarity="common"]  
-- works:   create:clipboard[create:clipboard_content={copied_values:{Frequencies:{First:{count:1,id:"minecraft:light_gray_dye"},Last:{count:1,id:"create:rose_quartz_lamp"}}}, pages:[[{checked:0b,icon:{},item_amount:0,text:"%icon= CV >>> get.Frequencies.First"},{checked:0b,icon:{},item_amount:0,text:">>>I(on.sneak) [f hello] WriteBelow"}]],previously_opened_page:0,read_only:0b,type:"written"},minecraft:max_stack_size=64,minecraft:lore=[],minecraft:enchantments={levels:{}},minecraft:repair_cost=0,minecraft:attribute_modifiers={modifiers:[]},minecraft:rarity="common"]  
-- edited:  create:clipboard[create:clipboard_content={copied_values:{Frequencies:{First:{id:"minecraft:light_gray_dye",count:1},Last:{id:"create:rose_quartz_lamp",count:1}}},type:"written",previously_opened_page:0,pages:[[{text:"%icon= CV >>> get.Frequencies.First",icon:{},item_amount:0,checked:0},{text:">>>I(on.sneak) [f hello] WriteBelow",icon:{},item_amount:0,checked:0}]],read_only:0}]
-- edited:  create:clipboard[create:clipboard_content={copied_values:{Frequencies:{First:{id:"minecraft:light_gray_dye",count:1},Last:{id:"create:rose_quartz_lamp",count:1}}},type:"written",previously_opened_page:0,pages:[[{text:"%icon= CV >>> get.Frequencies.First",icon:{},item_amount:0,checked:0},{text:" hello"},{text:">>>I(on.sneak) [f hello] WriteBelow",icon:{},item_amount:0,checked:0}]],read_only:0}]
-- 
-- create:clipboard[create:clipboard_content={"copied_values":{"Frequencies":{"First":{"id":"minecraft:light_gray_dye","count":1},"Last":{"id":"create:rose_quartz_lamp","count":1}}},"type":"written","previously_opened_page":0,"pages":[[{"text":"%icon= CV >>> get.Frequencies.First","icon":{},"item_amount":0,"checked":0},{"text":" hello"},{"text":">>>I(on.sneak) [f hello] WriteBelow","icon":{},"item_amount":0,"checked":0}]],"read_only":0}]



-- [lua] okkokko : create:clipboard[create:clipboard_content={copied_values:{Frequencies:{First:{count:1,id:"minecraft:light_gray_dye"},Last:{count:1,id:"create:rose_quartz_lamp"}}},pages:[[{checked:0b,icon:{},item_amount:0,text:"%icon= CV >>> get.Frequencies.First"},{checked:0b,icon:{},item_amount:0,text:">>>I(on.sneak) [f hello] WriteBelow"}]],previously_opened_page:0,read_only:0b,type:"written"},minecraft:max_stack_size=64,minecraft:lore=[],minecraft:enchantments={levels:{}},minecraft:repair_cost=0,minecraft:attribute_modifiers={modifiers:[]},minecraft:rarity="common"]  
-- [lua] okkokko : create:clipboard x1 (ItemStack)  
-- [lua] okkokko : {"Enchantments":{"levels":{}},"minecraft:attribute_modifiers":{"modifiers":{}},"minecraft:rarity":"common","minecraft:lore":{},"minecraft:enchantments":{"levels":{}},"minecraft:max_stack_size":64,"display":{"Lore":{}},"create:clipboard_content":{"copied_values":{"Frequencies":{"First":{"id":"minecraft:light_gray_dye","count":1},"Last":{"id":"create:rose_quartz_lamp","count":1}}},"type":"written","previously_opened_page":0,"pages":[[{"text":"%icon= CV >>> get.Frequencies.First","icon":{},"item_amount":0,"checked":0},{"text":">>>I(on.sneak) [f hello] WriteBelow","icon":{},"item_amount":0,"checked":0}]],"read_only":0},"minecraft:repair_cost":0,"RepairCost":0}  
-- [lua] okkokko : table: 53ff7ead  
-- [lua] okkokko : table: 6f261b14  


-- [lua] okkokko : create:clipboard[create:clipboard_content={copied_values:{Frequencies:{First:{count:1,id:"minecraft:light_gray_dye"},Last:{count:1,id:"create:rose_quartz_lamp"}}},pages:[[{checked:0b,icon:{},item_amount:0,text:"%icon= CV >>> get.Frequencies.First"},{checked:0b,icon:{},item_amount:0,text:">>>I(on.sneak) [f hello] WriteBelow"}]],previously_opened_page:0,read_only:0b,type:"written"},minecraft:max_stack_size=64,minecraft:lore=[],minecraft:enchantments={levels:{}},minecraft:repair_cost=0,minecraft:attribute_modifiers={modifiers:[]},minecraft:rarity="common"]  
-- [lua] okkokko : create:clipboard[create:clipboard_content={copied_values:{Frequencies:{First:{count:1,id:"minecraft:light_gray_dye"},Last:{count:1,id:"create:rose_quartz_lamp"}}},pages:[[{checked:0b,icon:{},item_amount:0,text:"%icon= CV >>> get.Frequencies.First"},{checked:0b,icon:{},item_amount:0,text:">>>I(on.sneak) [f hello] WriteBelow"}]],previously_opened_page:0,read_only:0b,type:"written"},minecraft:max_stack_size=64,minecraft:lore=[],minecraft:enchantments={levels:{}},minecraft:repair_cost=0,minecraft:attribute_modifiers={modifiers:[]},minecraft:rarity="common"]  
-- [lua] okkokko : CreativeCommand/ClipboardEffects:53 Could not parse item stack from string: 
-- create:clipboard[create:clipboard_content={"copied_values":{"Frequencies":{"First":{"id":"minecraft:light_gray_dye","count":1},"Last":{"id":"create:rose_quartz_lamp","count":1}}},"type":"written","previously_opened_page":0,"pages":[[{"text":"%icon= CV >>> get.Frequencies.First","icon":{},"item_amount":0,"checked":0},{"text":" hello"},{"text":">>>I(on.sneak) [f hello] WriteBelow","icon":{},"item_amount":0,"checked":0}]],"read_only":0}]
-- stack traceback:
--   CreativeCommand/ClipboardEffects:53: in function 'update'
--   CreativeCommand/ClipboardEffects:96: in function 'insertLine'
--   CreativeCommand/ClipboardEffects:112: in function 'call'
--   WriteBelow
-- |||compiles to|||
-- local input,call = ...; input = call("WriteBelow",input);
-- ; return input:1: in main chunk
--   invoke/NewSyntax:86: in function <invoke/NewSyntax:80>
--   [Java]: in function 'pcall'
--   invoke/Invoke:373: in function 'execute'
--   invoke/Invoke:470: in function 'runPage'
--   invoke/Invoke:515: in function <invoke/Invoke:503>
--   [Java]: in function 'pcall'
--   invoke/Invoke:555: in function <invoke/Invoke:549>
--   [Java]: in ?  


---comment
---@param copied_values CreateClipboard.copied_values
function ClipboardEffects:copied_values_set(copied_values)
    self:update(function(content)
        local out = Utils.table.copy(content)
        out["copied_values"] = copied_values
        return out
    end)
end
function ClipboardEffects:copied_values_get()
    return (ClipboardEffects:get() or {}).copied_values
end

--- creates a copy that is deep along the given path
--- creates a copy of the t where out[key] = copyByPath(t[key],...)
--- for nested read-only tables, or tables you don't want to modify
--- issue: if a value is missing it is still initialized in its parent as an empty table
---@param out table?
---@param t table
---@param key any
---@param ... any
function Utils.table.copyAlongPath1(out,t,key,...)
    if not t then
        return
    end
    out = Utils.table.copy(t,out)
    if key then
        out[key] = {}
        return out,Utils.table.copyAlongPath1(out[key],t[key],...)
    else
        return out
    end
end

--- 
--- creates a copy that is deep along the given path
--- also initializes nil to {}
---@param t table
---@param ... unknown
---@return ...
function Utils.table.copyAndInitAlongPath(t,...)
    local out = Utils.table.copy(t)
    local args = table.pack(...)
    local outs = {out}
    for i = 1, #args do
        local k = args[i]
        local w = Utils.table.copy(outs[i][k] or {})
        outs[i][k] = w
        outs[i + 1] = w
    end
    return table.unpack(outs)
end


-- --- creates a copy that is deep along the given path
-- --- also initializes nil to {}
-- ---@param t table
-- ---@param value any
-- ---@param ... unknown
-- ---@return ...
-- function Utils.table.copyAndInitAlongPathAndSet(t, value,...)

    
-- end



---
function ClipboardEffects:insertLine(page,row,line)
    self:update(function(content)
        local out, pages, pg = Utils.table.copyAndInitAlongPath(content,"pages",page)
        table.insert(pg,row,line)
        return out
    end)
end
---
function ClipboardEffects:insertPage(pos,page,turnTo)
    self:update(function(content)
        local out, pages = Utils.table.copyAndInitAlongPath(content,"pages")
        table.insert(pages,pos,page)
        if turnTo then
            out.previously_opened_page = (pos or #pages) - 1
        end
        return out
    end)
end
function ClipboardEffects:removePage(pos)
    self:update(function(content)
        local out, pages = Utils.table.copyAndInitAlongPath(content,"pages")
        table.remove(out.pages,pos)
        return out
    end)
end


---@param page integer
---@param row integer
---@param fun fun(inp:ClipboardLine?):ClipboardLine?
function ClipboardEffects:updateLine(page,row,fun)
    self:update(function(content)
        local out, pages, pg,rw = Utils.table.copyAndInitAlongPath(content,"pages",page,row)
        -- out.pages[page][row] = out.pages[page][row] and Utils.table.copy(out.pages[page][row]) -- worked slightly differently
        out.pages[page][row] = fun(out.pages[page][row])
        return out
    end)
end
---sets the line
---@param page integer
---@param row integer
---@param line ClipboardLine
function ClipboardEffects:setLine(page,row,line)
    self:update(function(content)
        local out, pages, pg = Utils.table.copyAndInitAlongPath(content,"pages",page)
        pg[row] = line
        return out
    end)
end


---overwrites multiple lines beginning at row
---@param page integer
---@param row integer
---@param lines ClipboardLine[]
function ClipboardEffects:setLines(page,row,lines)
    self:update(function(content)
        local out, pages, pg = Utils.table.copyAndInitAlongPath(content,"pages",page)
        Utils.table.move(lines,1,#lines,row,pg)
        return out
    end)
end

--- shorthand
function ClipboardEffects:writeCopied(page,row)
    
    -- self:setLine(page,row,)
    self:update(function(content)
        local out, pages, pg = Utils.table.copyAndInitAlongPath(content,"pages",page)
        pg[row] = {text = toJson(content.copied_values), checked = 0, item_amount = 0, icon = {}}
        return out
    end)
end

---flips the page
---@param page integer
function ClipboardEffects:changePage(page)
    self:update(function(content)
        local out = Utils.table.copy(content)
        out.previously_opened_page = page
        return out
    end)
end




--- warning: overwrites the line below.
Invoke:registerByValue("WriteBelow",function (self, rest, input)
    if self.plr ~= player then
        return
    end
    local page = self.env_page_index
    local row = Utils.string.plusMinusRelative(rest,self.env_line_index,"+1") or (self.env_line_index + 1)
    if type(input) == "string" then
        if string.match(input,"^%s*$") then
            input = input .. "_" -- stops the line from being removed
        end
        ClipboardEffects:setLine(page,row,ClipboardEffects.utils.make_clipboardLine(input))
    elseif type(input) == "table" then
        ClipboardEffects:setLine(page,row,input)
    end
end)

--- overwrites the lines below.
Invoke:registerByValue("WriteLines",function (self, rest, input)
    if self.plr ~= player then return end
    assert(type(input) == "table")
    local page = self.env_page_index
    local row = Utils.string.plusMinusRelative(rest,self.env_line_index,"+1") or (self.env_line_index + 1)
    ClipboardEffects:setLines(page,row,input)
end)


--- shorthand
Invoke:registerByValue("WriteCopied",function (self, rest, input)
    local page = self.env_page_index
    local row = Utils.string.plusMinusRelative(rest,self.env_line_index,"+1") or (self.env_line_index + 1)
    if self.plr ~= player then
        return
    end
    ClipboardEffects:writeCopied(page,row)
end)



Invoke:registerByValue("ClipboardContent",function (self, rest, input)
    if self.plr ~= player then
        return
    end
    return self.content.content
end)


Invoke:registerByValue("CopiedValues",function (self, rest, input)
    if self.plr ~= player then
        return
    end
    return ClipboardEffects:copied_values_get()
    -- local content = self.content.content
    -- return content.copied_values
end)



Invoke:registerByValue("SetCopiedValues",function (self, rest, input)
    if self.plr ~= player then
        return
    end
    if rest ~= "" then
        log(rest)
        input = parseJson(rest)
    end
    -- if type(input) == "string" then
    --     input = parseJson(input)
    -- end
    ClipboardEffects:copied_values_set(input)
end)




--- changes the icon of (by default current) line
Invoke:registerByValue("WriteIcon",function (self, rest, input)
    if self.plr ~= player then
        return
    end
    local page = self.env_page_index
    local row = Utils.string.plusMinusRelative(rest,self.env_line_index,"+0") or self.env_line_index
    ClipboardEffects:updateLine(page,row,function (inp)
        ---@type ClipboardLine
        inp = inp or {text = "", checked = 0, item_amount = 0, icon = {}}
        inp.icon = input
        -- inp.item_amount = inp.item_amount + 1
        return inp
    end)
end)

local empty_page = {{text = "", checked = 0, item_amount = 0, icon = {}}}


Invoke:registerByValue("AsClipboardLine",function (self, rest, input)
    if type(input) == "string" then
        return self:newmutable{text = input, checked = 0, item_amount = 0, icon = {}}
    end
end)





Invoke:registerByValue("InsertPage",function (self, rest, input)
    if self.plr ~= player then
        return
    end
    local page = self.env_page_index + 1
    ClipboardEffects:insertPage(page,input or empty_page, true)
end)


--- for testing, see if there is an error even with nothing changed
Invoke:registerByValue("ClipboardUpdateNothing",function (self, rest, input)
    if self.plr ~= player then
        return
    end

    ClipboardEffects:updateNothing()
end)

---takes in "n"|"+n"|"-n"
---@param str string
---@param relativeTo number
---@return number?
function Utils.string.plusMinusRelative(str,relativeTo,default)
    local sign,ns = string.match(str,"([%+%-]?)(%d+)")
    local n = tonumber(ns)
    if n then
        local page
        if sign == "" then
            return n
        elseif sign == "+" then
            return relativeTo + n
        elseif sign == "-" then
            return relativeTo - n
        end
    else
        if default then
            return Utils.string.plusMinusRelative(default,relativeTo)
        end
        return
    end
end


Invoke:registerByValue("RemovePage",function (self, rest, input)
    if self.plr ~= player then
        return
    end
    local p = Utils.string.plusMinusRelative(rest,self.env_page_index)
    if p then
        ClipboardEffects:removePage(p)
    end
end)

Invoke:registerByValue("ChangePage",function (self, rest, input)
    if self.plr ~= player then
        return
    end

    local p = Utils.string.plusMinusRelative(rest,self.env_page_index)
    if p then
        ClipboardEffects:changePage(p)
    end

end)

---comment
---@param text any
---@param icon any
---@param checked any
---@param item_amount any
---@return ClipboardLine
function ClipboardEffects.utils.make_clipboardLine(text,icon,checked,item_amount)
    return {
        text = text or "",
        icon = icon or {},
        checked = checked and checked ~= 0 and 1 or 0,
        item_amount = item_amount or 0
    }
end

--- formats a table in a create:clipboard
---@param obj table
---@return ClipboardLine[]
function ClipboardEffects.utils.nbtViewClipboard(obj,out, prefix)

    out = out or {}
    prefix = prefix or ""
    local function q(text,icon)
        table.insert(out, ClipboardEffects.utils.make_clipboardLine(prefix..":\n"..text,icon))
    end
    if type(obj) == "table" then
        if obj.id then
            q(toJson(obj),obj)
        elseif not next(obj) then
            q(toJson(obj))
        else
            for key, value in pairs(obj) do
                ClipboardEffects.utils.nbtViewClipboard(value,out,prefix .. "." .. key)
            end
        end
    else
        q(toJson(obj))
    end
    return out
end


Invoke:registerByValue("BoardViewTable",function (self, rest, input)
    return ClipboardEffects.utils.nbtViewClipboard(input,self:newmutable{},rest)
end)



local initialize = require "invoke.initialize"

-- if the copied_values is different than what's on this page, and it's not the first 2 ticks on this page, create a new page for that copied_values and turn to it
initialize:newLine'>>>fun.CopiedValuesX:'
    -- '[set._pcv]'
    'O(CopiedValues)'
    '[E [J] say]'
    'I( [args(equal)[J][var._pcv]] not)' 
    'ite([while.page] not)'
        '{['
            '[args(extend)[CopiedValuesInsertPage][BoardViewTable]] InsertPage'
        ']' --'ChangePage.+1'
    '}'
    'O(var._pcv) [parseJson] SetCopiedValues'

--- if it is the second tick on this page, load the copied_values from this page
-- initialize:newLine'>>>fun.CopiedValuesB: I(on.page) O(var._pcv) [parseJson] SetCopiedValues'
-- initialize:newLine'>>>fun.CopiedValuesX: [run.CopiedValuesA] run.CopiedValuesB'
-- initialize:newLine'>>>fun.PrintBoard_pcv: I(on.page) O(var._pcv) O(parseJson) O(BoardViewTable) WriteLines'

Invoke:registerByValue("CopiedValuesInsertPage",function (self, rest, input)
    
    --- input: CopiedValues
    -- if not input then return end
    
        ---@type ClipboardLine[]
    return self:newmutable{

        {
            text = {text = "clear\n----", insertion = ">>>[RemovePage.+0][cancel.page]", color = "red"},
            icon = {id = "minecraft:barrier",count = 1},
            item_amount = 0,
            checked = 1
        },
        {
            text = {text = "-", insertion = (">>>[set._pcv:text.%s] \n; >>>run.CopiedValuesX"):format(toJson(input))},
            icon = {},
            item_amount = 0,
            checked = 0
        },
        -- {
        --     text = ">>>",
        --     icon = {},
        --     item_amount = 0,
        --     checked = 0
        -- },
        -- {
        --     text = ">>>run.PrintBoard_pcv",
        --     icon = {},
        --     item_amount = 0,
        --     checked = 0
        -- }
    }
    -- self:call("InsertPage", lines)
    
end)

-- text = {extra= 
            --     {
            --         {
            --             hoverEvent={action="show_item",contents={count=1,id="create:rose_quartz_lamp"}},
            --             translate="block.create.rose_quartz_lamp"},
            --         {color="black",text=" x1"},
            --         {color="gray",text=" | 0▤ +1"}
            --     },
            --     text = ""},
            -- icon = {}, 

--- >>>I(on.sneak) O(CopiedValues) I( [args(equal)[J][text %s]] not)
-- {extra:[{hoverEvent:{action:"show_item",contents:{count:1,id:"create:rose_quartz_lamp"}},translate:"block.create.rose_quartz_lamp"},{color:"black",text:" x1"},{color:"gray",text:" | 0▤ +1"}],text:""}

-- /setblock 20481034 129 20499455 create:clipboard[face=floor,facing=west,waterlogged=false,written=true]{components:{"create:clipboard_content":{pages:[[{checked:0b,icon:{count:1,id:"create:redstone_link"},item_amount:1,text:{extra:[{hoverEvent:{action:"show_item",contents:{count:1,id:"create:redstone_link"}},translate:"block.create.redstone_link"},{color:"black",text:"
--  x1"},{color:"gray",text:" | 0▤ +1"}],text:""}},{checked:0b,icon:{count:1,id:"create:rose_quartz_lamp"},item_amount:1,text:{extra:[{hoverEvent:{action:"show_item",contents:{count:1,id:"create:rose_quartz_lamp"}},translate:"block.create.rose_quartz_lamp"},{color:"black",text:"
--  x1"},{color:"gray",text:" | 0▤ +1"}],text:""}}]],previously_opened_page:0,read_only:1b,type:"written"},"minecraft:custom_name":'{"italic":false,"translate":"create.materialChecklist"}'}}

return ClipboardEffects