
local Clipboard = require"./Writing"


--- when a player (or even a mob) has a clipboard in their hand,
--- it is read and parsed as commands.
--- 
--- each line is its own command
--- 
--- a checked line is disabled
--- 
--- visible in offhand, visible in mainhand, visible always
--- modes can be set for each page
--- generally only the currently open page is active, but pages can be imported as a command.
--- a page can also be set to not run when it is open, instead only when imported.


--- conditions: hold/offhand specific item, Sneak

---@alias ibool integer

---@class ClipboardLine
---@field text string|table
---@field icon table | {id: Minecraft.itemID, count: integer}
---@field item_amount number
---@field checked ibool

---@class ClipboardContent
---@field pages ClipboardLine[][]
---@field type string
---@field read_only ibool
---@field previously_opened_page integer
---@field copied_values? any



---@class Invoke
---@field content Writing
---@field plr Entity
Invoke = {}



Invoke.RENDER_ON_SKULLS = true
Invoke.RENDER_NEAR_ME = true
Invoke.ENABLE = true
Invoke.ENABLE_OTHERS = true


Invoke.__index = Invoke


function Invoke.newInstance(content,plr)
    return setmetatable({content=content,plr=plr},Invoke)
end


---comment
---@param entity Entity
function Invoke.extract(entity,slot)
    local item = entity:getItem(slot or 1)
    return Clipboard.extract(item,entity)
    -- if item.id ~= "create:clipboard" then return end
    -- local content = item.tag["create:clipboard_content"]
    -- return content


end

--- uses parseJson with surrounding {} added
--- invoke okkokko action = Store, target = PickBlock, updateOn=Sneak, repeat=rise, key=["blocks",NEXT]
--- invoke okkokko action = Clear, target = [Store,"blocks",ALL] -- clears the stored blocks.
--- invoke okkokko action = ShowData, target = [Store,"blocks",ALL]
--- invoke okkokko action = Clear, target = PickInfo -- removes the info.
--- 

Invoke.hostname = "okkokko"


--- todo: when a line is parsed wrong, the clipboard will stop execution until it is reopened

---comment
---@param text string
function Invoke:parse_line(text)
    if type(text) ~= "string" then
        self:logUnexpected("not text",type(text),text)
        return
    end
    local _, _, minus,X, name, rest = string.find(string.gsub(text,"^%s*%>%>%>","invokeX okkokko ",1),"^%s*(%-?)invoke(X?)%s+(%S*)%s+(.*)$")
    -- if not rest then
    --     _, _, minus, rest = string.find(text,"(%-?)%>%>%s+(.*)$")
    --     name = Invoke.hostname
    -- end
    -- log(text)
    if not rest then return end
    if name ~= Invoke.hostname and name ~= "*" then
        return
    end
    if minus ~= "" then
        -- private. exit if not the client holding this.
    end
    if X == "X" then
        return rest
    end

    local succ, dt = pcall(parseJson,rest)
    if succ then
        return dt
    else
        -- logTable(dt)
        self:logParseError(dt,"\n",rest,"\n",text)
        self:stop_for_player()
        -- log(rest)
    end
end

Invoke.functions = {}
-- Invoke.keywords = {}
---@type {[string] : FunctionDoc}
Invoke.function_docs = {}
Invoke.function_docs_by_section = {}

---@class FunctionDoc
---@field key string
---@field docs {text: string?, rest:string?, value:any?,  example:string?}[]
---@field alt_keys string[]
---@field invoke Invoke
---@field func fun()
---@field section string?
local function_metatable = {
}
function_metatable.__index = function_metatable

---@class FunctionDoc
Invoke.function_metatable = function_metatable

---@param tbl {text: string?, rest:string?, value:any?, example:string?}
function function_metatable:addDoc(tbl)
    self.docs[#self.docs+1] = tbl
    return self
end

---@param name string
---@return FunctionDoc
function function_metatable:addAlternateNames(name,...)
    for index, value in ipairs({name,...}) do
        self.alt_keys[#self.alt_keys+1] = value
        self.invoke:_registerDoc(value,self)
    end
    return self
end

---@param section string
function function_metatable:setSection(section)
    self.section = section
    if not self.invoke.function_docs_by_section[section] then
        self.invoke.function_docs_by_section[section] = {}
    end
    self.invoke.function_docs_by_section[section][#self.invoke.function_docs_by_section[section]] = self.key
    return self
end

function function_metatable:explain()
    return toJson({docs = self.docs, alternative_keys = self.alt_keys[1] and self.alt_keys})
end

function Invoke:_registerDoc(key,doc)
    if self.functions[key] then
        error("multiple assignments for the same function name: " .. tostring(key))
    end
    self.functions[key] = doc.func
    self.function_docs[key] = doc
    return doc
end

---a function
---@param key string
---@param func fun(self:Invoke,value:table,rest:string):...
---@return FunctionDoc
function Invoke:register(key,func)
    assert (string.match(key,"^%a*$")) -- the key must be made up of letters
    return self:_registerDoc(key,
        setmetatable({invoke=self,key=key,docs={},alt_keys={},func=func},function_metatable)
    )
end
function Invoke:run(key,tbl,rest)
    if false and self.functions[key] then
        local succ, val = pcall(self.functions[key],self,tbl,rest or "")
        if succ then
            return val
        else
            self:log("error in invoke: ", key, rest, tbl, val)
        end
    end
    return self.functions[key](self,tbl,rest or "")
end

---runs each command in the table
---@param tbl table
---@param plr Entity
function Invoke:runTable_(tbl)
    if tbl.Literal then -- just for optimization. band-aid
        return tbl.Literal
    end
    local out
    for key, value in pairs(tbl) do
        out = self:materializeBranch(key,value)
    end
    return out
end


--- currently identical to :register
--- rest is the captured part: "key(.sub1.sub2)"
---@param key string
---@param func fun(self:Invoke,value:table,rest:string):unknown?
function Invoke:registerKeyword(key,func)
    return self:register(key,func)
end


---a function, with the values set.
---@param key string
---@param func fun(self:Invoke,rest:string,input:unknown):...?
---@return FunctionDoc
function Invoke:registerByValue(key,func)
    return self:register(key,function (self, value, rest)
        return func(self,rest,self:materializeBranch(value))
    end)
end

---a function, with the values set.
---@param key string
---@param func fun(self:Invoke,input:unknown):...?
---@return FunctionDoc
function Invoke:registerByValueNoRest(key,func)
    return self:register(key,function (self, value, rest)
        return func(self,self:materializeBranch(value))
    end)
end

---todo: make arguments possibly nil or asserted
---@generic T: string
---@param key string
---@param args {[integer]: T}
---@param func fun(self:Invoke,rest:string,input:{[T|string]:unknown}):...?
---@return FunctionDoc
function Invoke:registerWithArgs(key,args,func)

    local asserts = {}
    --- removes ? and ! so they don't change the param value.
    local args = Utils.table.map(args,function (b, index)
        local asse = false
        local a = string.gsub(b,"[%?%!]",function (t)
            -- log(args,b,t)
            if t == "!" then
                asse = true
            end
            return ""
        end)
        if asse then
            asserts[a] = true
        end
        return a
    end)


    return self:register(key,function (self, value, rest)
        -- log(key,args, value,value.Literal)
        if self:isArgs(value and value.Literal) then
            local rg = {}
            for index, v in pairs(value.Literal) do
                rg[args[index] or index] = v
            end -- copies value.Literal as well as changes numbers to names.
            for key, value in pairs(asserts) do
                assert(rg[key],key .. " not found")
            end
            return func(self,rest,rg)
        end
        local l = {}
        for i, v in ipairs(args) do
            if value[v] ~= nil then
                l[v] = self:materializeBranch(value[v])
            else
                l[v] = self:getVariable(v)
            end
        end
        return func(self,rest,l)
    end)
end

---@generic T: string
---@param key string
---@param args {[integer]: T}
---@param func fun(self:Invoke,input:{[T]:unknown}):...?
---@return FunctionDoc
function Invoke:registerWithArgsNoRest(key,args,func)
    return self:registerWithArgs(key,args,function (self, rest, input)
        return func(self,input)
    end)
end

---a function, with the values set.
---@param key string
---@param func fun(self:Invoke,rest:string):...?
---@return FunctionDoc
function Invoke:registerOnlyRest(key,func)
    return self:register(key,function (self, value, rest)
        return func(self,rest)
    end)
end

---for now just Invoke:register. 
---@param key string
---@param func fun(self:Invoke,value:table,rest:string):...
---@return FunctionDoc
function Invoke:registerByName(key,func)
    return self:register(key,func)
end

---for now just Invoke:register. 
---@param key string
---@param func fun(self:Invoke,value:table,rest:string):...
---@return FunctionDoc
function Invoke:registerOld(key,func)
    return self:register(key,func)
end

function Invoke:splitWordRest(word)
    return string.match(word,"^%s*(%a*)%.?(.*)$")
end

--- todo: add tags that set the result to a variable, and... 
---     could this be implemented by wrapping tbl in {Literal=<tbl>}
---     is the start.rest split done with arguments? 
---currently calls the key with value={}
---@param word string|table
---@param tbl unknown?
---@return unknown?
function Invoke:materializeBranch(word,tbl)
    if not word then return end
    if type(word) == "table" then
        return self:runTable_(word)
    end
    if type(word) ~= "string" then
        log(word)
        error("not table or string")
    end
    local start,rest = self:splitWordRest(word)
    -- local _,_,start,rest = string.find(word,"^([^%.]*)%.?(.*)$")
    if self.functions[start] then
        -- log(start,rest)
        return self:run(start,tbl,rest)
    else
        error("unknown word:\n"..word .. "\nstart: " .. (start or "nil") .. "\nrest: " .. (rest or "nil"))
        return word
    end
end
Invoke.runTable = Invoke.materializeBranch

---
---@param word any
---@param matValue any
---@return unknown?
function Invoke:call(word,matValue)
    return self:materializeBranch(word,{Literal = matValue})
end


-- todo: make it so a clipboard next to a head is also read.

function Invoke:execute(data)
    -- logTable(data)
    local succ, ret = pcall(self.materializeBranch,self,data)
    if not succ then
        self:log(ret)
        self:stop_for_player()
    end
    -- self:materializeBranch(data)
end

local globalPageTag = "global"

Invoke.ephemeral_infos = {}

function Invoke:reinitialize()
    self.substitutions = {}
    self.canceledEarly = false
    if self.ephemeral_infos then
        for key, value in pairs(self.ephemeral_infos) do
            value:remove()
        end
    end
    -- self.ephemeral_infos = {}
end
function Invoke:addgsub(pattern,repl,page,rec)
    self.substitutions[#self.substitutions+1] = {pattern=pattern,repl=repl,page=page,rec=rec}
end

--- makes it so gsub doesn't affect things until unfreezegsub is called.
--- allows making multiple gsubs that would error when partially applied
function Invoke:freezegsub()
    self.frozengsub = #self.substitutions
end
function Invoke:unfreezegsub()
    self.frozengsub = nil
end
Invoke.max_substitutions = 0x400
function Invoke:substitute(text,page)
    for index, value in ipairs(self.substitutions) do
        local count
        local total_count = 0
        if ((not self.frozengsub) or self.frozengsub >= index) and ((not value.page) or value.page == page) then
            self:logSubstitution(":", value.pattern, value.repl)
            self:logSubstitution("+",text)
            repeat
                text, count = string.gsub(text,value.pattern,value.repl)
                total_count = total_count + count
                self:logSubstitution("-",text,count)
                if total_count > self.max_substitutions then
                    error("exceeded max substitution limit of " .. self.max_substitutions .. "for one line: " .. text)
                end
            until (not value.rec) or count == 0
        end
    end
    return text
end


function Invoke:logSubstitution(...)
    -- return log(...)
end

function Invoke:pageTagPresent(page,tag)
    local w = page and page[1]
    if not (w and w.checked == 0) then
        return false
    end
    local text = w.text
    local st, en, q = string.find(text,tag)
    return not not st
    
end


function Invoke:isPageActive(index)
    if self.content:isOpen() then return false end
    if self.canceledEarly then return false end
    if index == self.content:selectedPageIndex() then
        return true
    end
    if self.content:pageTagPresent(index,globalPageTag) then
        return true
    end
    return false
end

function Invoke:runPage(index)
    if not self:isPageActive(index) then
        return
    end
    -- local current_page = self.content.pages[index]
    -- if not current_page then
    --     return
    -- end
    self.env_page_index = index
    for word, line_number in self.content:pageIter(index) do
        self.env_line_index = line_number
        local dt = self:parse_line(self:substitute(word,index))
        if dt then
            self:execute(dt)
        end
        if self.canceledEarly then
            self.env_page_index = nil
            self.env_line_index = nil
            return
        end
    end
    self.env_page_index = nil
    self.env_line_index = nil
end
Invoke.erroredPlayers = {}

function Invoke:stop_for_player()
    if self.plr:isLoaded() then
        Invoke.erroredPlayers[self.plr:getUUID()] = true
    end
end
function Invoke:is_stopped()
    if self.plr:isLoaded() then
        return Invoke.erroredPlayers[self.plr:getUUID()]
    else
        return true
    end
end

function Invoke:resume_for_player()
    if self.plr:isLoaded() then
        Invoke.erroredPlayers[self.plr:getUUID()] = nil
    end
end

---comment
function Invoke:contents()
    if not self.content then return end
    Invoke.alwaysActive.content:setOpen(self.content:isOpen())
    if self.content:isOpen() then
        self:resume_for_player()
        return
    end
    if self:is_stopped() then
        return
    end
    self:reinitialize()
    for i in self.content:pageIndices() do
        self:runPage(i)
        if self.canceledEarly == "page" then
            self.canceledEarly = false
        end
    end
    -- local page_index = content.previously_opened_page + 1
    -- local current_page = pages[page_index]
    -- if not current_page then
    --     -- logTable(content,4)
    --     return
    -- end
    -- for index, line in ipairs(current_page) do
    --     local text = line.text
    --     local checked = line.checked==1
    --     if not checked then
    --         local dt = self:parse_line(text)
    --         if dt then 
    --             self:execute(dt,plr)
    --         end
    --     end
    -- end

end

function Invoke:cancelEarly()
    self.canceledEarly = true
end

function Invoke:cancelPage()
    self.canceledEarly = "page"
end



function Invoke.readPlayers()
    local players = world.getPlayers()
    Invoke.updatePlayerTracked(players)
    for name, plr in pairs(players) do
        local content = Invoke.extract(plr) or Invoke.extract(plr,2)
        if content then
            local s,r =  pcall(Invoke.contents,Invoke.newInstance(content,plr))
            if not s then
                Utils.meta.log_once("Invoke.contents error:",r)
            end
            -- Invoke:contents(content,plr)
        end
    end
    local o,s = pcall(Invoke.DoAlwaysActive)
    if not o then
        log(s)
    end
end

function Invoke:log(...)
    return log(...)
end

function Invoke:logUnexpected(...)
    return log(...)
end

function Invoke:logParse(...)
    return log(...)
end

function Invoke:logParseError(...)
    return log(...)
end




if Invoke.ENABLE and (avatar:getPermissionLevel() == "MAX" or Invoke.LOWER_PERMISSION) and (host:isHost() or Invoke.ENABLE_OTHERS)  then
    events.WORLD_TICK:register(Invoke.readPlayers)
end


-- events.SKULL_RENDER:register(function (delta, block, item,...)
--     -- if block then
--     --     Invoke:createInfo(block:getPos(),"okkokko's skull")
--     -- end
--     -- log(delta,block,item,...)
--     if not player:isLoaded() then return end
--     -- if Invoke.startedSneaking(player) then
--     --     -- log(infoSkull:partToWorldMatrix())
--     -- end

--     -- return true
-- end)
-- events.SKULL_RENDER:register(Invoke.readPlayers)

function Invoke:restContains(rest,pat)
    if not pat then return end
    return string.match("."..(rest or "") .. ".","%."..pat.."%.")
end


---@type {[string]: fun(self:Invoke,rest:string):string}
Invoke.function_compiles = {}
--- incomplete.
--- return a sequence of lines to insert into load(), where there exist variables input and call
--- note that the default behaviour is to return `string.format('input = call(%q,input);',word)`
---@param func fun(self:Invoke,rest:string):string
---@return FunctionDoc
function function_metatable:compilation(func)
    for index, value in ipairs(self.alt_keys) do
        Invoke.function_compiles[value] = func
    end
    return self
end

--- makes the compilation just the native code.
---@param func fun(rest:string,self:Invoke):string
---@return FunctionDoc
function function_metatable:native(func)
    self:compilation(function (self,rest)
        return self:compileCall(func(rest,self))
        
    end)
    return self
end

-- defers to :compilation
---@param key string
---@return FunctionDoc
function Invoke:registerCompilation(key)
    return self:registerByValue(key,function (self, rest, input)
        error("not compile called")
        return self:callCompile(key.."."..rest,input)
    end)
end
-- 
---@param key string 
---@param func fun(rest:string,self:Invoke):string
---@return FunctionDoc
function Invoke:registerNative(key,func)
    return self:registerByValue(key,function (self, rest, input)
        -- log("not compile called",rest)
        return self:callCompile(func(rest,self),input)
    end):native(func)
end

return Invoke