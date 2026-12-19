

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
    
    local content = Utils.table.deepCopy(ClipboardEffects:get())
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
    local content = Utils.table.deepCopy(ClipboardEffects:get())
    if content then
        self:to()
        self:recordOld()
        self.content = content
        return self
    else
        return
    end
end
function ClipboardIO:flush()
    -- self.old_content = self.content -- todo: what if you don't flush and this is mutated
    ClipboardEffects:set(self.content)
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
    return toJson(new) ~= toJson(old), new, old -- could be replaced with a proper comparison?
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


Utils.json = {}


---
---@param iter fun(i: integer):string
---@return string[]
function ClipboardEffects.utils.substituteBack(iter)
    local out = {}
    local pointer = 1

    local function f()
        local cur = pointer
        pointer = pointer + 1
        out[cur] = string.gsub(iter(cur),"@",f)
        return out[cur]
    end
    f()
    return out
end

--- program
--- moves copied_values to pointer, with substitutions
function ClipboardIO:write_copied()
    local copied = self:copied_values()
    local w, replacements = ClipboardEffects.utils.substitutionPicks2(copied)
    self:write_line(w,{id="create:clipboard",count=1})
    for index, value in ipairs(replacements) do
        local icon
        if type(value) == "table" and value.id then
            icon = value
        end
        self:write_line(toJson(value),icon)
    end
    return self
end
function ClipboardIO:read_substitutions()

    local s = self:text()
    local l = self:line_pos()
    -- self:skip(-1)

    local sbt = ClipboardEffects.utils.substituteBack(function (i)
        return self:skip():text() or "NOT FOUND"
    end)
    self:to_line(l)

    for index, value in ipairs(sbt) do
        self:skip()
        local prs = parseJson(value)
        if type(prs) == "table" and prs.id then
            self:set_icon(prs)
        end
    end
    self:to_line(l)
    self:set_line(sbt[1])

    return self
end



function ClipboardIO:execute_program()
    
    -- self:refresh()

    self:to(1,1)
    if self:text() ~= "Clipboard program" then
        return
    end
    self.spa = self:selectedPageIndex()

    self:to_selected()

    local changed_copied_values = self:hasChanged(self.copied_values)

    local changed_selectedPageIndex = self:hasChanged(self.selectedPageIndex)
    
    local changed_selectedPage,new_sp,old_sp = self:to_selected():hasChanged(self.page)

    if changed_selectedPage then
        local ns = toJson(new_sp)
        local os = toJson(old_sp)
        log(ns)
        log(os)
        logJson("\n",ns, "\n\n", os, "\n",os == ns, "\n\n")
    end

    if changed_selectedPageIndex or changed_selectedPage then

        self:read_substitutions()

        self:flush()
    end -- materializes cybergoggles page change


    if changed_copied_values then
        logJson("changed ")
        logJson(" ", self.spa)
        logJson(" ", self:selectedPageIndex())
        self:to_selected()
        logJson(" ", self.pointer_page)
        self:next_page()
        logJson(" ", self.pointer_page)
        self:insert_page{ClipboardEffects.utils.make_clipboardLine("test2")}:end_page():write_copied():set_selectedPageIndex():flush()
        
    end



end



-- {"Frequencies":{"First":{"id":"minecraft:mangrove_planks","count":1},"Last":{"id":"minecraft:leather_horse_armor","count":1,"components":{"minecraft:dyed_color":{"rgb":10133972}}}}}{"Frequencies":{"First":@,"Last":@}}{"id":"minecraft:mangrove_planks","count":1}{"id":"minecraft:leather_horse_armor","count":1,"components":{"minecraft:dyed_color":{"rgb":10133972}}}

-- {"Frequencies":{"First":{"id":"minecraft:mangrove_planks","count":1},"Last":{"id":"minecraft:leather_horse_armor","count":1,"components":{"minecraft:dyed_color":{"rgb":10133972}}}}}{"Frequencies":{"First":@,"Last":@}}{"id":"minecraft:mangrove_planks","count":1}{"id":"minecraft:leather_horse_armor","count":1,"components":{"minecraft:dyed_color":{"rgb":10133972}}}

-- [lua] okkokko : [{"text":"{\"Frequencies\":{\"First\":{\"id\":\"minecraft:mangrove_planks\",\"count\":1},\"Last\":{\"id\":\"minecraft:leather_horse_armor\",\"count\":1,\"components\":{\"minecraft:dyed_color\":{\"rgb\":10133972}}}}}","icon":{},"item_amount":0,"checked":0},{"text":"{\"Frequencies\":{\"First\":@,\"Last\":@}}","icon":{"id":"create:clipboard","count":1},"item_amount":0,"checked":0},{"text":"{\"id\":\"minecraft:mangrove_planks\",\"count\":1}","icon":{"id":"minecraft:mangrove_planks","count":1},"item_amount":0,"checked":0},{"text":"{\"id\":\"minecraft:leather_horse_armor\",\"count\":1,\"components\":{\"minecraft:dyed_color\":{\"rgb\":10133972}}}","icon":{"id":"minecraft:leather_horse_armor","count":1,"components":{"minecraft:dyed_color":{"rgb":10133972}}},"item_amount":0,"checked":0}]  
-- [lua] okkokko : [{"text":"{\"Frequencies\":{\"First\":{\"id\":\"minecraft:mangrove_planks\",\"count\":1},\"Last\":{\"id\":\"minecraft:leather_horse_armor\",\"count\":1,\"components\":{\"minecraft:dyed_color\":{\"rgb\":10133972}}}}}","icon":{},"checked":0,"item_amount":0},{"text":"{\"Frequencies\":{\"First\":@,\"Last\":@}}","icon":{"id":"create:clipboard","count":1},"item_amount":0,"checked":0},{"text":"{\"id\":\"minecraft:mangrove_planks\",\"count\":1}","icon":{"id":"minecraft:mangrove_planks","count":1},"item_amount":0,"checked":0},{"text":"{\"id\":\"minecraft:leather_horse_armor\",\"count\":1,\"components\":{\"minecraft:dyed_color\":{\"rgb\":10133972}}}","icon":{"id":"minecraft:leather_horse_armor","count":1,"components":{"minecraft:dyed_color":{"rgb":10133972}}},"item_amount":0,"checked":0}]  

-- {"Frequencies":{"First":{"id":"minecraft:mangrove_planks","count":1},"Last":{"id":"minecraft:leather_horse_armor","count":1,"components":{"minecraft:dyed_color":{"rgb":10133972}}}}}{"Frequencies":{"First":@,"Last":@}}{"id":"minecraft:mangrove_planks","count":1}{"id":"minecraft:leather_horse_armor","count":1,"components":{"minecraft:dyed_color":{"rgb":10133972}}}

-- {"Frequencies":{"First":{"id":"minecraft:mangrove_planks","count":1},"Last":{"id":"minecraft:leather_horse_armor","count":1,"components":{"minecraft:dyed_color":{"rgb":10133972}}}}}{"Frequencies":{"First":@,"Last":@}}{"id":"minecraft:mangrove_planks","count":1}{"id":"minecraft:leather_horse_armor","count":1,"components":{"minecraft:dyed_color":{"rgb":10133972}}}
-- false







Clipboard_me = nil

if host:isHost() then
    events.TICK:register(function ()
        if not Clipboard_me then
            Clipboard_me = ClipboardIO.open()
        else
            Clipboard_me = Clipboard_me:refresh()
        end
        if not Clipboard_me then
            return
        end

        Clipboard_me:execute_program()



    end)
end

