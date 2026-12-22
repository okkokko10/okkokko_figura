

require"./ClipboardEffects"



---@param obj any
---@param mode "no_recursion"?
---@param visited table? -- handles self-reference
function Utils.table.deepCopy(obj,mode,visited)
    visited = visited or {}
    if type(obj) ~= "table" then
        return obj
    end
    if visited[obj] then
        if mode == "no_recursion" then
            error("forbidden recursion detected")
        end
        return visited[obj]
    end
    local out = {}
    visited[obj] = out

    local appears = {}
    for key, value in pairs(obj) do
        local vt = Utils.table.deepCopy(value,mode,visited)
        out[key] = vt
        
    end
    return out,visited
end




---@class ClipboardIO
---@field content ClipboardContent
---@field pointer_page integer
---@field pointer_line integer
local ClipboardIO = {}
ClipboardIO.__index = ClipboardIO
ClipboardIO.__type = ClipboardIO
ClipboardEffects.ClipboardIO = ClipboardIO


function ClipboardIO.open()
    
    local content = Utils.table.deepCopy((ClipboardEffects:get()))
    if not content then
        return
    end
    
    return setmetatable({content = content, pointer_page = 1, pointer_line = 1},ClipboardIO)
end

function ClipboardIO:hasContent()
    return not not self.content
end

function ClipboardIO:recordOld()
    self._old= setmetatable({content = self.content, pointer_page = self.pointer_page, pointer_line = self.pointer_line},ClipboardIO)
    return self
end
--- returns the previous recorded old version or self if it doesn't exist
function ClipboardIO:old()
    if self._old then
        return self._old:to(self.pointer_page,self.pointer_line)
    end
    return self
end


function ClipboardIO:refresh()
    local content = Utils.table.deepCopy((ClipboardEffects:get()))
    if content then
        self:to()
        self:recordOld()
        self.content = content
        self.flushed = false
        return self
    else
        return
    end
end
function ClipboardIO:flush()
    -- self.old_content = self.content -- todo: what if you don't flush and this is mutated
    local item = ClipboardEffects:createItem(Utils.json.deliteralize_toJson(self.content))
    self.flushed = item
    return self
end



-- idea: inherit from Writing
--#region copied from Writing.Clipboard

function ClipboardIO:getPage(index)
    return self.content.pages[index]
end
function ClipboardIO:pageCount()
    return #self.content.pages
end
function ClipboardIO:selectedPageIndex()
    return self.content.previously_opened_page + 1
end
function ClipboardIO:isOpen()
    return self.content.type ~= "written"
end
--#endregion

function ClipboardIO:set_selectedPageIndex(num)
    self.content.previously_opened_page = (num or self.pointer_page) - 1
    return self
end

--- goes to page
function ClipboardIO:to_page(num)
    self.pointer_page = num
    self.pointer_line = 1
    return self
end

function ClipboardIO:to(page,line)
    self.pointer_page = page or 1
    self.pointer_line = line or 1
    return self
end



--- goes to line on page
---@param num number
---@return ClipboardIO
function ClipboardIO:to_line(num)
    self.pointer_line = num
    return self
end

--- goes to the selected (opened) page
function ClipboardIO:to_selected()
    return self:to_page(self:selectedPageIndex())
end

---MUTATION
---makes the clipboard be opened from the page at the pointer.
---@return ClipboardIO
function ClipboardIO:select_page()
    return self:set_selectedPageIndex(self.pointer_page)
end


function ClipboardIO:page()
    return self.content.pages[self.pointer_page]
end

function ClipboardIO:line()
    return (self:page() or {})[self.pointer_line]
end

function ClipboardIO:text()
    local l = self:line()
    if not l then return end
    local t = l.text
    if type(t) == "table" then
        return t.text or ""
    else
        return t or ""
    end
end

function ClipboardIO:line_pos()
    return self.pointer_line
end

function ClipboardIO:skip(line_count)
    self.pointer_line = self.pointer_line + (line_count or 1)
    return self
end

function ClipboardIO:newline()
    self:skip(1)
    table.insert(self:page(),self.pointer_line,ClipboardEffects.utils.make_clipboardLine)
    return self
end

function ClipboardIO:set_cbline(line)
    self:page()[self.pointer_line] = line
    return self
end

--- needs line to exist
function ClipboardIO:set_icon(icon)
    self:line().icon = icon
    return self
end

--- needs line to exist
function ClipboardIO:set_text(text)
    self:line().text = text
    return self
end

---writes this line
---@param line ClipboardLine
---@return self
function ClipboardIO:write_cbline(line)
    table.insert(self:page(),self.pointer_line,line)
    return self:skip(1)
end

function ClipboardIO:set_line(text,icon,checked,item_amount)
    return self:set_cbline(ClipboardEffects.utils.make_clipboardLine(text,icon,checked,item_amount))
end

---writes a line
---@param text any
---@param icon any
---@param checked any
---@param item_amount any
---@return ClipboardIO
function ClipboardIO:write_line(text,icon,checked,item_amount)
    return self:write_cbline(ClipboardEffects.utils.make_clipboardLine(text,icon,checked,item_amount))
end

function ClipboardIO:write_line_match(line)
        if type(line) == "table" and (line.icon or (line.checked ~= nil)) then
            return self:write_line(line.text,line.icon,line.checked,line.item_amount)
        end
        return self:write_line(line)
    
end

---comment
---@param lines any
function ClipboardIO:write_lines(lines)
    for index, value in ipairs(lines) do
        self:write_line_match(value)
    end
    return self
end


---currently does not support self-reference
---@param a any
---@param b any
---@return boolean
function Utils.table.deepEquals(a,b)
    if type(a) ~= "table" or type(b) ~= "table" then
        return a == b
    end
    for key, value in pairs(b) do
        if a[key] == nil then return false end
    end
    for key, value in pairs(a) do
        if not Utils.table.deepEquals(value,b[key]) then return false end
    end
    return true
end



function ClipboardIO:copied_values()
    return self.content.copied_values
end

--- given a method name, returns whether an external change has modified its output
function ClipboardIO:hasChanged(property)
    if type(property) == "string" then
        property = self[property]
    end
    local old = assert(property)(self:old())
    local new = property(self)
    return not Utils.table.deepEquals(new,old), new, old
end

---removes the page and returns it
---@return ClipboardLine[]?
function ClipboardIO:remove_page()
    return table.remove(self.content.pages,self.pointer_page)
end

function ClipboardIO:clear_page()
    self.content.pages[self.pointer_page] = {}
    return self
end

function ClipboardIO:insert_page(page)
    table.insert(self.content.pages,self.pointer_page,page)
    return self
end

function ClipboardIO:end_page()
    self.pointer_line = #self:page() + 1
    return self
end


---moves this page to another position, and move there
---@param new_pnum integer
function ClipboardIO:move_page(new_pnum)
    local page = self:page()
    self:remove_page()
    return self:to(new_pnum):insert_page(page)
end

function ClipboardIO:next_page(amount)
    self.pointer_page = self.pointer_page + (amount or 1)
    return self
end

--- idea: have the form of the copied values in one line and then substitutable values later
--- have the substitutable values also be substitutable, in an inverted stack



Utils.json = {}


Utils.json.default_sentinel = "#E&Ad3="

---deliteralize(toJson({abc=literalize(toJson(x))})) == toJson({abc = x})
---@param json_str string
---@param sentinel string?
---@return string
function Utils.json.literalize(json_str,sentinel)
    -- idea: contain an escaping character so that it's only detected 1 layer deep,
    sentinel = sentinel or Utils.json.default_sentinel
    return string.format("<%s\\<%s>%s\\>",sentinel,json_str,sentinel)
    -- return "<".. sentinel .. "<" .. json_str .. ">" .. sentinel .. ">"
end


function Utils.json.deliteralize(outer_json_str,sentinel)
    sentinel = sentinel or Utils.json.default_sentinel
    return string.gsub(outer_json_str,('"<%s\\\\<(.-)>%s\\\\>"'):format(sentinel,sentinel),function (x)
        return parseJson('"' .. x .. '"')
    end)
end

function Utils.json.deliteralize_toJson(obj,sentinel)
    return Utils.json.deliteralize(toJson(obj),sentinel)
end



--- 
---@param obj table
function ClipboardEffects.utils.substitutionPicks(obj)
    local function isSubstitubable(t)
        return type(t) ~= "table" or (t.id or not next(t))
    end

    local replacements = {}

    local counter = 0
    local function add_replacement(v)
        counter = counter + 1
        local str = "@#½" .. counter
        replacements[counter] = v
        return str
    end

    local function f(t)
        
        if isSubstitubable(t) then
            return add_replacement(t)
        elseif type(t) == "table" then
            local o = {}
            for key, value in pairs(t) do
                o[key] = f(value)
            end
            return o
        else
            return t
        end
    end

    local out = f(obj)

    return out,replacements
end


--- returns a json string and a list to substitute into it for each "@" in it
---@param obj table
---@return string
---@return any[]
function ClipboardEffects.utils.substitutionPicks2(obj)
    local o, replacements = ClipboardEffects.utils.substitutionPicks(obj)

    local js = toJson(o)
    local srt = {}

    --- remove numbers, and sort replacements such that numbers are not needed

    local w = string.gsub(js,'"@#½(%d*)"',function (d)
        local n = tonumber(d)
        srt[#srt+1] = replacements[n]
        return '@'
    end)
    return w, srt
end


function ClipboardEffects.utils.from_shorthand(str)
    
    return str
end

---
---@param iter fun(i: integer):string?
---@return string[]
function ClipboardEffects.utils.substituteBack(iter)
    local out = {}
    local pointer = 1

    local function f()
        local cur = pointer
        local st = iter(cur)
        pointer = pointer + 1
        if not st then
            return
        end
        out[cur] = ClipboardEffects.utils.from_shorthand(string.gsub(st,"@",f))
        return out[cur]
    end
    f()
    return out
end


--- PROGRAM
--- moves copied_values to pointer, with substitutions
function ClipboardIO:write_copied()
    local copied = self:copied_values()
    local w, replacements = ClipboardEffects.utils.substitutionPicks2(copied)
    self:write_line(w,{id="create:clipboard",count=1})
    for index, value in ipairs(replacements) do
        local icon
        if type(value) == "table" and value.id then -- recognizes as an item
            -- icon = value
        end
        self:write_line(toJson(value),icon)
    end
    return self
end

--- todo: make it so :write_copied() can be made with chaining this and writing self:copied_values() plainly
function ClipboardIO:form_substitutions()
    error "not implemented"
end

function ClipboardIO.validate_copied_values(json_str)
    return pcall(ClipboardEffects.createItem, ClipboardEffects,'{"copied_values":' ..json_str .. ',"pages":[],"type":"written","previously_opened_page":0,"read_only":0}')
end


function ClipboardIO:push_pos()
    self._pos_stack = {pointer_line = self.pointer_line, pointer_page = self.pointer_page, next = self._pos_stack}
    return self
end
function ClipboardIO:pop_pos()
    self.pointer_page = self._pos_stack.pointer_page
    self.pointer_line = self._pos_stack.pointer_line
    self._pos_stack = self._pos_stack.next
    return self
end
function ClipboardIO:swap_pos()
    self.pointer_page,self._pos_stack.pointer_page = self._pos_stack.pointer_page,self.pointer_page
    self.pointer_line,self._pos_stack.pointer_line = self._pos_stack.pointer_line,self.pointer_line
    return self
end


function ClipboardIO:write_cv(json_str)
    json_str = json_str or self:text()
    local sj,js = pcall(parseJson, json_str)
    if not sj then return self end
    
    local s, r = ClipboardIO.validate_copied_values(json_str)
    if s then
        -- logJson("write_cv: ",json_str)
        self.content.copied_values = js -- Utils.json.literalize(json_str)
    else
        logJson("\nfail\n", json_str,"\n",r)
    end
    return self
end


--- PROGRAM
function ClipboardIO:read_substitutions()

    local s = self:text()
    self:skip(-1)
    local l = self:line_pos()


    local sbt = ClipboardEffects.utils.substituteBack(function (i)
        return self:skip():text()
    end)
    -- logTable(sbt)
    self:to_line(l)

    for index, value in ipairs(sbt) do
        self:skip()
        local s, prs = pcall(parseJson,value)
        if s and type(prs) == "table" and prs.id then
            local e, w = Utils.item.validate_item(value)
            if e then
                self:set_icon(prs)
            else
                -- log(w)
                self:set_icon({id = "minecraft:barrier", count = 1})
            end
        end
    end
    self:skip():set_line(sbt[1])
    -- self:to_line(l)

    return self
end

function ClipboardIO:isChecked()
    return (self:line() or {}).checked == 1
end

--- todo: integrate with redstone link scanning (maybe store data on a clipboard)

--- todo: "locked" values: when you store a copyvalue from the world, in this mode the current page takes on that copyvalue only in the unlocked parts.
---       For when you want to change the first frequency but not the second 


--- PROGRAM
function ClipboardIO:execute_program1()
    
    -- self:refresh()

    self:to(1,1)
    if self:text() ~= "Clipboard program" then
        return
    end
    if self:skip():hasChanged(self.text) then -- if the second line of the first page is different, don't do anything. it's an identifier for a clipboard
        return
    end

    -- if self:selectedPageIndex() == 1 then
    --     return
    -- end
    -- local changed_copied_values = self:hasChanged(self.copied_values)

    self:to_selected()

    local changed_copied_values = self:hasChanged(self.copied_values)

    local changed_selectedPageIndex = self:hasChanged(self.selectedPageIndex)
    
    local changed_selectedPage,new_sp,old_sp = self:to_selected():hasChanged(self.page)

    if changed_selectedPage then
        
    end

    if self:selectedPageIndex() == 1 then
        if changed_selectedPageIndex then
            self:flush()
        end
    else
        if (changed_selectedPageIndex or changed_selectedPage) then
    
            self:to_selected()
            
            -- self:read_substitutions()
            if not self:isChecked() then
                self:execute()
            end
            self:flush()
            
        end -- materializes cybergoggles page change
    end


    if changed_copied_values then
        -- logJson("changed ")
        -- logJson(" ", self:selectedPageIndex())
        self:to_selected()
        -- logJson(" ", self.pointer_page)
        self:next_page()
        self:insert_page{ClipboardEffects.utils.make_clipboardLine("|copyvalue")}
        :end_page()
        :push_pos()
        :write_copied()
        :pop_pos()
        :read_substitutions()
        :set_selectedPageIndex():flush()
    end
    return changed_selectedPageIndex
end

---PROGRAM
function ClipboardIO:copyvalue()
    return self:skip():read_substitutions():write_cv()
    -- self:execute("|skip|read_substitutions|flush|write_cv")
end

--- todo: press ITEM_KEYBIND+Num (maybe R?) to check/uncheck lines on the clipboard

--- |read_substitutions|write_cv

function ClipboardIO:execute(t)
    t = t or self:text()
    
    if not t then return end
    -- logJson("\n")
    for start,sep,a in string.gmatch(t,"%f[^|]%s*([^|%s]*)%s*(:?)(.-)%f[|\0]") do
        --- modeled after >>>call
        -- logJson("|",start,sep,a)
        if sep ~= "" then
            local vars3 = parseJson("[" .. a .. "]")
            self[start](self,table.unpack(vars3))
        else
            self[start](self)
        end
    end
end



-- {"Frequencies":{"First":{"id":"minecraft:mangrove_planks","count":1},"Last":{"id":"minecraft:leather_horse_armor","count":1,"components":{"minecraft:dyed_color":{"rgb":10133972}}}}}{"Frequencies":{"First":@,"Last":@}}{"id":"minecraft:mangrove_planks","count":1}{"id":"minecraft:leather_horse_armor","count":1,"components":{"minecraft:dyed_color":{"rgb":10133972}}}

-- {"Frequencies":{"First":{"id":"minecraft:mangrove_planks","count":1},"Last":{"id":"minecraft:leather_horse_armor","count":1,"components":{"minecraft:dyed_color":{"rgb":10133972}}}}}{"Frequencies":{"First":@,"Last":@}}{"id":"minecraft:mangrove_planks","count":1}{"id":"minecraft:leather_horse_armor","count":1,"components":{"minecraft:dyed_color":{"rgb":10133972}}}

-- [lua] okkokko : [{"text":"{\"Frequencies\":{\"First\":{\"id\":\"minecraft:mangrove_planks\",\"count\":1},\"Last\":{\"id\":\"minecraft:leather_horse_armor\",\"count\":1,\"components\":{\"minecraft:dyed_color\":{\"rgb\":10133972}}}}}","icon":{},"item_amount":0,"checked":0},{"text":"{\"Frequencies\":{\"First\":@,\"Last\":@}}","icon":{"id":"create:clipboard","count":1},"item_amount":0,"checked":0},{"text":"{\"id\":\"minecraft:mangrove_planks\",\"count\":1}","icon":{"id":"minecraft:mangrove_planks","count":1},"item_amount":0,"checked":0},{"text":"{\"id\":\"minecraft:leather_horse_armor\",\"count\":1,\"components\":{\"minecraft:dyed_color\":{\"rgb\":10133972}}}","icon":{"id":"minecraft:leather_horse_armor","count":1,"components":{"minecraft:dyed_color":{"rgb":10133972}}},"item_amount":0,"checked":0}]  
-- [lua] okkokko : [{"text":"{\"Frequencies\":{\"First\":{\"id\":\"minecraft:mangrove_planks\",\"count\":1},\"Last\":{\"id\":\"minecraft:leather_horse_armor\",\"count\":1,\"components\":{\"minecraft:dyed_color\":{\"rgb\":10133972}}}}}","icon":{},"checked":0,"item_amount":0},{"text":"{\"Frequencies\":{\"First\":@,\"Last\":@}}","icon":{"id":"create:clipboard","count":1},"item_amount":0,"checked":0},{"text":"{\"id\":\"minecraft:mangrove_planks\",\"count\":1}","icon":{"id":"minecraft:mangrove_planks","count":1},"item_amount":0,"checked":0},{"text":"{\"id\":\"minecraft:leather_horse_armor\",\"count\":1,\"components\":{\"minecraft:dyed_color\":{\"rgb\":10133972}}}","icon":{"id":"minecraft:leather_horse_armor","count":1,"components":{"minecraft:dyed_color":{"rgb":10133972}}},"item_amount":0,"checked":0}]  

-- {"Frequencies":{"First":{"id":"minecraft:mangrove_planks","count":1},"Last":{"id":"minecraft:leather_horse_armor","count":1,"components":{"minecraft:dyed_color":{"rgb":10133972}}}}}{"Frequencies":{"First":@,"Last":@}}{"id":"minecraft:mangrove_planks","count":1}{"id":"minecraft:leather_horse_armor","count":1,"components":{"minecraft:dyed_color":{"rgb":10133972}}}

-- {"Frequencies":{"First":{"id":"minecraft:mangrove_planks","count":1},"Last":{"id":"minecraft:leather_horse_armor","count":1,"components":{"minecraft:dyed_color":{"rgb":10133972}}}}}{"Frequencies":{"First":@,"Last":@}}{"id":"minecraft:mangrove_planks","count":1}{"id":"minecraft:leather_horse_armor","count":1,"components":{"minecraft:dyed_color":{"rgb":10133972}}}
-- false






---@type ClipboardIO?
Clipboard_me = nil

local ENABLED = true

local last_hotbarslot

if host:isHost() and ENABLED then
    events.TICK:register(function ()
        if Keybind_ctrl:isPressed() then return end

        local hb = Utils.player.getSelectedHotbarSlot()
        if hb ~= last_hotbarslot then
            last_hotbarslot = hb
            Clipboard_me = nil
        end
        
        if not Clipboard_me then
            Clipboard_me = ClipboardIO.open()
        else
            Clipboard_me = Clipboard_me:refresh()
            -- Clipboard_me.flushed = false
        end
        if not Clipboard_me then
            return
        end

        local changed_selectedPageIndex = Clipboard_me:execute_program1()
        if Clipboard_me.flushed then
            local local_clipboard = host:getSlot(ClipboardEffects:getSlotKey())
            -- logJson("flushed,", " ")
            host:setActionbar("flushed")
            if Extra.transfer_clipboard_content_locally(Clipboard_me.flushed,local_clipboard) or changed_selectedPageIndex then
                Extra.sendClipboardEditPacket(hb,local_clipboard)
                host:setActionbar("packet sent")
            end
        end



    end)
end

