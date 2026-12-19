
local LOGGING = false


---@class DB<N,K,H,F>
---@field keyname `N`
---@field data {[H] : {[`N`] : K, [F] : any}}
---@field keyhash fun(key:K):H
---@field indexes table
---@field i_indexes any[]
---@field indexing_hashes table
---@field LOGGING boolean|fun(...)?
local DB = {}
DB.__index = DB


function Utils.functions.id(...)
    return ...
end

---@generic N,K,H
---@param keyname `N`
---@param keyhash? fun(key:K):H
---@return DB<N,K,H,N>
function DB.create(keyname,keyhash)
    return setmetatable(
    {
        data = {},indexes={},i_indexes={},indexing_hashes={},
        keyname=keyname or "key",
        keyhash = keyhash or Utils.functions.id
        
    },DB)
end



---@generic N,K,H,F,Q
---@param self DB<N,K,H,F>
---@param name `Q`
---@param hash unknown
---@param type any
---@return DB<N,K,H,F|`Q`>
function DB:setup_index(name,hash,type)
    self.i_indexes[#self.i_indexes+1] = name
    self.indexes[name] = {}
    self.indexing_hashes[name] = hash or Utils.functions.id
    return self
end

---doesn't do anything


---@generic N,K,H,F,Q
---@param self DB<N,K,H,F>
---@param name `Q`
---@param type any
---@return DB<N,K,H,F|`Q`>
function DB:inform_field(name,type)
    return self
end


function DB:gethash(tbl)
    return self.keyhash(tbl[self.keyname])
end

function Utils.table.getDefaultEmptyInit(tbl,key)
    local out = tbl[key]
    if out == nil then
        out = {}
        tbl[key] = out
    end
    return out
end


---@package
function DB:init_indexes(record,hash)
    for key, indexing in pairs(self.indexes) do
        local q = record[key]
        local hk = self.indexing_hashes[key](q)
        if hk ~= nil then
            local bucket = Utils.table.getDefaultEmptyInit(indexing,hk)
            bucket[hash] = record
        end
    end
end

--- shouldn't this check equality first to return early?
---@package
function DB:update_indexing(record,hash,field,old,new)
    local indexing = self.indexes[field]
    if not indexing then
        return
    end
    old = self.indexing_hashes[field](old)
    if old ~= nil then
        local bucket = Utils.table.getDefaultEmptyInit(indexing,old)
        bucket[hash] = nil
    end
    new = self.indexing_hashes[field](new)
    if new ~= nil then
        local bucket = Utils.table.getDefaultEmptyInit(indexing,new)
        bucket[hash] = record
    end
end



---adds a data item only if it did not exist beforehand 
---@return boolean
function DB:add_first(record)
    if self:get(record[self.keyname]) then
        return false
    end
    self:add(record)
    return true
end


---@param key K
function DB:get(key)
    return self.data[self.keyhash(key)]
end

function DB:getField(key,field)
    local q = self:get(key)
    return q and q[field]
end

---@generic N,K,H,F,Q
---@param self DB<N,K,H,F>
---@param record {[F]: any}
function DB:add(record)
    
    self.was_updated = true
    -- logTable(record)
    local hash = self:gethash(record)
    local t = Utils.table.getDefaultEmptyInit(self.data,hash)
    for key, value in pairs(record) do
        local old = t[key]
        self:update_indexing(t,hash,key,old,value)
        t[key] = value
    end
    if self.LOGGING then
        if type(self.LOGGING) == "function" then
            self.LOGGING(t)
        else
            logTable(t)
        end
    end
    return t
end


function DB:update(record,field,value)
    return self:add{
        [self.keyname]=record[self.keyname],
        [field] = value
    }
end

---returns a set 
---@param field `F`
---@param value any
---@return table
function DB:index(field,value)
    local k = self.indexing_hashes[field](value)
    return k and self.indexes[field][k] or {}
end

---
---@param field any
---@return table
function DB:index_table(field)
    return self.indexes[field]
end

--- todo: have a user interface
function DB:Command(com)
    
end




return DB