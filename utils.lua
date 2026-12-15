Utils = {}

Utils.Sublevel = {}

-- copied from https://discord.com/channels/1129805506354085959/1234218592187453452/1499007047818154054 
-- we have to raycast twice because sublevel rotation gives some offset
local _sabelSubLevelOffset = vec(0, 10000, 0)

--- copied from https://discord.com/channels/1129805506354085959/1234218592187453452/1499007047818154054 
---@param pos Vector3
---@return Vector3
function Utils.Sublevel.sableSublevelToWorld(pos)
  if not Utils.Sublevel.isInSublevel(pos) then
    return pos
  end
  -- return pos
  local pos1 = pos + _sabelSubLevelOffset
  local pos2 = pos - _sabelSubLevelOffset
  local _, hitPos1 = raycast:block(pos1, pos1)
  local _, hitPos2 = raycast:block(pos2, pos2)
  return (hitPos1 + hitPos2) * 0.5
end

Utils.math = {}

-- copied from https://discord.com/channels/1129805506354085959/1129811275380162730/1501029819964457130 
function Utils.math.directionToEulerAngle(dirVec)
    return vec(0, 180, 0)-vec(-math.deg(math.atan2(dirVec.y, dirVec.xz:length())), -math.deg(math.atan2(dirVec.x, dirVec.z)), 0)
end

function Utils.math.floor(x,r)
  r = r or 1
  return math.floor(x/r) * r
  
end


NewlineLists = true

Utils.string = {}

function Utils.string.prettierLists(str)
  if NewlineLists then
  return (str or ""):gsub(",",",\n"):gsub("{","{ ")
  else
    return (str or ""):gsub(",", ", "):gsub("{","{ ")

  end
end


---checks that str fits inside the dimensions of model
---@param str string
---@param model number|string
---@return boolean
function Utils.string.correctlyFormatted(str,model)
    if type(model) == "string" then
        local v = client.getTextDimensions(model)
        model = v.x+v.y
    end
    local v = client.getTextDimensions(str)
    return v.x+v.y <= model
    
end



---comment
---@param pos Vector3
---@return Matrix3
---@return Vector
function Utils.Sublevel.sublevelRotationMatrix3(pos)
  if not pos then
    error("pos not given")
  end
  if not Utils.Sublevel.isInSublevel(pos) then
    return matrices.mat3(),pos
  end
  local center = Utils.Sublevel.sableSublevelToWorld(pos)
  local x = Utils.Sublevel.sableSublevelToWorld(pos + vec(1,0,0))
  local y = Utils.Sublevel.sableSublevelToWorld(pos + vec(0,1,0))
  local z = Utils.Sublevel.sableSublevelToWorld(pos + vec(0,0,1))

  return matrices.mat3(x-center,y-center,z-center),center
  
end

function Utils.Sublevel.sublevelRotationMatrix(pos)
  return Utils.Sublevel.sublevelRotationMatrix3(pos):augmented()
end

function Utils.Sublevel.sublevelRotationMatrixInv3(pos)
  if not Utils.Sublevel.isInSublevel(pos) then
    return matrices.mat3()
  end
  return Utils.Sublevel.sublevelRotationMatrix3(pos):invert()
end

function Utils.Sublevel.sublevelRotationMatrixInv(pos)
  if not Utils.Sublevel.isInSublevel(pos) then
    return matrices.mat4()
  end
  return Utils.Sublevel.sublevelRotationMatrix3(pos):invert():augmented()
end



function Utils.Sublevel.isInSublevel(pos)
  return pos.x > 20000000
end

function Utils.Sublevel.nilInAerospace(pos)
  return (not Utils.Sublevel.isInSublevel(pos) or nil) and pos
end


PS = 16
---quickly make a Vector3
---@param num number?
---@return Vector
---@diagnostic disable-next-line: lowercase-global
function vec3(num)
  num = num or 0
  return vec(num,num,num)
end

---the position matrix of the coordinate in world space.
---the materialized coordinate is in the origin.
---by default multiplies the coordinate by 16
---@param pos Vector3
---@param posScaling? number
---@return Matrix4
---@return boolean loaded
function Utils.Sublevel.sublevelPositionMatrix(pos,posScaling)
  local mat,v = Utils.Sublevel.sublevelRotationMatrix3(pos)
  local worked = not Utils.Sublevel.isInSublevel(v)
  return mat:augmented():translate((posScaling or PS) * v),worked
end



-- https://stackoverflow.com/questions/51181222/lua-trailing-space-removal
function Utils.string.stripWhitespace(str)
  return string.gsub(str, '^%s*(.-)%s*$', '%1')
end

Utils.ID = {}



---@package
Utils._idConstructors = {}

---using Utils.ID.from() with an unregistered ID of form !<keyword>:<arg> registers it as an ID corresponding to this func
---@generic S
---@param keyword string
---@param func fun(arg:string):S|nil
function Utils.registerIDConstructor(keyword,func)
  Utils._idConstructors[keyword] = func
end

Utils.ID.LOG_CONSTRUCTING = false

---@package
---creates a new object if it doesn't exist yet.
---@generic S
---@param id ID<S>
---@param checkType? Type<S>
---@return S|nil
function Utils.constructFromID(id,checkType)
  if type(id) ~= "string" then return end
  local _, _, keyword, name =  string.find(id,"^!(.*):(.*)$")
  if keyword then
    local f =Utils._idConstructors[keyword]
    if f then
      if Utils.ID.LOG_CONSTRUCTING then log("constructing: ",keyword,name,f) end
      local out = f(name)
      if not out then
      log("failure: ",keyword,name,f)
      end
      return out
    else
      log("unrecognized keyword:",keyword, "used with",name)
    end
    -- return Positioning.playerNameFollower(name)
  end
  

end

--- Utils.ID.set and Utils.ID.from using a field
Utils.ID.field = setmetatable({},{
  ---@generic S
  ---@param t any
  ---@param k ID<S>
  ---@return S
  __index = function (t, k)
    return assert(Utils.ID.from(k),k)
  end,
  ---@generic S
  ---@param t any
  ---@param k ID<S>
  ---@param v S
  __newindex = function (t, k, v)
    Utils.ID.set(v,k)
  end
})

---adds a callback to once the variable of that id is set.
---@generic S
---@type {[ID<S>|string]:fun(s:S)}
Utils.ID.inits = setmetatable({},{
  ---@generic S
  ---@param t any
  ---@param k ID<S>
  ---@param v fun()
  __newindex = function (t, k, v)
    Utils.ID.init(k,v)
  end
})


---@package
Utils._idInv = {}
---@package
Utils._ids = {}

---@generic S
---@param self S
---@param id ID<S>
---@return S
function Utils.ID.set(self,id)
   if Utils._idInv[id] then
    error("multiple variables with id " .. id) -- .. " " .. _FloatingObject_ids[id] .. " " .. self)
   end
   if Utils._ids[self] then
    error("trying to add multiple ids to variable: " .. Utils._ids[self] .. " -> " .. id) -- .. " " .. Utils._ids[id] .. " " .. self)
   end
   Utils._ids[self] = id
   Utils._idInv[id] = self
   Utils.ID._launch_inits(id,self)
   return self
end

--- removes the object from the ID database.
---@generic S
---@param x S|ID<S>
---@return boolean? existed_beforehand -- you could assert this to debug
function Utils.ID.clear(x)
  local id = Utils._ids[x]
  if id then
    Utils._idInv[id] = nil
    Utils._ids[x] = nil
    return true
  else
    local sl = Utils._idInv[x]
    if sl then
      Utils._idInv[x] = nil
      Utils._ids[sl] = nil
      return true
    else
      return
      -- error( "trying to clear nonexistent id: " .. type(self) .. " " .. tostring(self))
    end

  end
end


---@generic S
---@param id ID<S>
---@param checkType? Type<S>
---@return S|nil
function Utils.ID.from(id,checkType)
    local w = Utils._idInv[id]
    if id and not w then
      w = Utils.constructFromID(id)
      if w then
        Utils.ID.set(w,id)
      end
    end

    if checkType and type(w) ~= checkType then
      error("id " .. id .. " was expected to be " .. checkType .. ", instead was " .. type(w))
    end
    return w
end

Utils.ID.isID = Utils.ID.from -- temp
Utils.ID.hasID = Utils.ID.get -- temp


---@generic S
---@param self S
---@return ID<S>|nil
function Utils.ID.get(self)
    return Utils._ids[self]
end

---@generic S
---@alias IDS<S> S|ID<S>

---@generic S
---@param ids IDS<S>
---@param checkType? Type<S>
---@return S|nil
function Utils.ID.materialize(ids,checkType)
  if type(ids) == "string" then
    return Utils.ID.from(ids,checkType)
  else
    return ids
  end
end

---@generic S
---@return { [ID<S>] : S }
function Utils.ID.listIDd()
  return Utils._idInv
end


---@package
Utils._id_inits = {}
---
---@generic S
---@param id ID<S>
---@param func fun(s:S)
function Utils.ID.init(id,func)
  local fr = Utils.ID.from(id)
  if fr then
    func(fr)
  else
    if not Utils._id_inits[id] then
      Utils._id_inits[id] = {}
    end
    Utils._id_inits[id][#Utils._id_inits[id]+1] = func
  end
end

---@package
function Utils.ID._launch_inits(id,v)
  local t = Utils._id_inits[id]
  if not t then return end
  local i = 1
  while i <= #t do -- in case the table is updated? wait, if init is called in the middle then it just instantly runs...
    t[i](v)
    i = i + 1
  end
  Utils._id_inits[id] = nil
end

---@generic S
---@class ID<S>


---@generic S
---@class IdUtil<S>
---@field setID fun(self:S,id:ID<S>):S
---@field fromID fun(id:ID<S>):S|nil
---@field getID fun(self:S):ID<S>|nil


---comment
---@generic S
---@param class IdUtil<S>
function Utils._registerIDChaining(class)
  class.setID = Utils.ID.set
  class.fromID = Utils.ID.from
  class.getID = Utils.ID.get
  return class
end


function Utils.setMatrixPos(matrix,pos)
  return matrix:translate(-matrix:getColumn(4).xyz+pos)
end


function Utils.vectorString(vector)
  return table.concat({vector:unpack()}," ")
end

---to set vectors as table keys.
---@param vector Vector
---@return unknown
function Utils.vectorHash(vector)
  return Utils.vectorString(vector)
end


Utils.entity = {}

--- todo: replace instances of .isLoaded with this
function Utils.entity.isEntity(obj)
  return (obj.isLoaded) and obj
end

Utils.table = {}


-- -@generic K,V
-- -@param from {[K]: V}
-- -@param out {[V]: K}?
-- -@return {[V]: K}




---@generic K,V
---@param from {[K]: V}
---@param out {[V]: K}?
---@return {[V]: K}
function Utils.table.inverted(from,out)
  out = out or {}
  for key, value in pairs(from) do
    out[value] = key
  end
  return out
  
end

--- `out[a] = left[ right[ a : A ] : B ] : C`
---@generic A,B,C
---@param left {[B]: C}
---@param right {[A]: B}
---@param out {[A]: C}?
---@return {[A]: C}
function Utils.table.compose(left,right,out)
  out = out or {}
  for key, value in pairs(right) do
    out[key] = left[value]
  end
  return out
end



--- `out[a] = f( t[ a ] )`
---@generic A,B,C
---@param t {[A]: B}
---@param f fun(b:B,index:A):C
---@param out {[A]: C}?
---@return {[A]: C}
function Utils.table.map(t,f,out)
  out = out or {}
  for key, value in pairs(t) do
    out[key] = f(value,key)
  end
  return out
end



---@generic T
---@param t T
---@param out T?
---@return T
function Utils.table.copy(t,out)
  out = out or {}
  for key, value in pairs(t) do
    out[key] = value
  end
  return out

end

---
---@generic B,C
---@param f fun(b:B,index:integer): { [integer] : C }
---@param t {[integer]: B}
---@param out {[integer]: C}?
---@return {[integer]: C}
function Utils.table.flatmap(t,f,out)
  out = out or {}
  for key, value in ipairs(t) do
    local cl = f(value,key)
    for index, v in ipairs(cl) do
      out[#out+1] = v
    end
  end
  return out
end


---takes a key-value pair ⟨k,v⟩ from t and sets the key-value pair f(v,k) to out
---@generic K,V,V2,K2
---@param t {[K] : V}
---@param f fun(v:V,k:K):V2,K2
---@param out {[K2] : V2}?
---@return {[K2] : V2}
function Utils.table.remap(t,f,out)
  out = out or {}
  for key, value in pairs(t) do
    local v,k = f(value,key)
    out[k] = v
  end
  return out
end


---@generic K,V,V2,K2
---@param t {[K] : V}
---@param f fun(v:V,k:K): {[K2] : V2}
---@param out {[K2] : V2}?
---@return {[K2] : V2}
function Utils.table.flatremap(t,f,out)
  out = out or {}
  for key, value in pairs(t) do
    local cl = f(value,key)
    for k, v in pairs(cl) do
      out[k] = v
    end
  end
  return out
end

function Utils.table.equals(a,b)
  for key, value in pairs(a) do
    if value ~= b[key] then return false end
  end
  for key, value in pairs(b) do
    if value ~= a[key] then return false end
  end
  return true
end




---@package
Utils.table._kmode = {__mode='k'}

---a table with weak keys, such that if the key is garbage collected, the value is removed as well. -AI
---@return table
function Utils.table.kmode()
    return setmetatable({},Utils.table._kmode)
end


function Utils.nop()
  
end

Utils.Nop = setmetatable({},{__index = function (t,k) return Utils.nop end})

Utils.functions = {}


function Utils.functions.compose(f,g)
  return function (...)
    return Utils.functions.composed(f,g,...)
  end
end
function Utils.functions.call(f,x,...)
  if type(f) == "function" then
    return f(x,...)
  elseif type(f) == "table" and f[1] then
    return Utils.functions.call(f[1],f[2],x,...)
  -- else
  --   return f[x](f,...)
  -- elseif type(f) == "string" then
  end

  
end

function Utils.functions.composed(f,g,...)
  return Utils.functions.call(f,Utils.functions.call(g,...))
end
function Utils.functions.bothd(f,g,...)
  Utils.functions.call(f,...)
  return Utils.functions.call(g,...)
end

function Utils.functions.both(f,g,...)
  return function (...)
    return Utils.functions.bothd(f,g,...)
  end
end

function Utils.functions.curry(f,x)
  return function (...)
    return f(x,...)
  end
  
end

FU = Utils.functions

function Utils.table.range(stop,start)
  local i = (start or 1) - 1
  return function ()
    i = i + 1
    if i > stop then return end
    return i
  end
end


---@param a1  table
---@param f   integer
---@param e   integer
---@param t   integer
---@param a2? table
---@return table a2
function Utils.table.move(a1, f, e, t, a2)
  a2 = a2 or a1
  local offset = t - f
  for i = f, e do
    a2[i+offset] = a1[i]
  end
  return a2

end


--[[ 
/figura run Sleep:queue(30,Utils.functions.composed, log, host.getScreenSlot, host,0)

slot 0 in inventory is the crafting result

]]




function Utils.math.edgesToPosScale(pos1,pos2)
    return (pos1+pos2)/2, Utils.math.vectorAbs(pos2-pos1)
end


function Utils.math.vectorAbs(vector)
    return vector:applyFunc(math.abs)
end

---@param matrix Matrix
---@param func fun(vector:Vector,col:number):Vector
function Utils.math.matrix4ApplyFuncVector(matrix,func)
    return matrices.mat4(func(matrix[1],1),func(matrix[2],2),func(matrix[3],3),func(matrix[4],4))
end
---@param matrix Matrix
---@param func fun(vector:Vector,col:number):Vector
function Utils.math.matrix3ApplyFuncVector(matrix,func)
    return matrices.mat3(func(matrix[1].xyz,1),func(matrix[2].xyz,2),func(matrix[3].xyz,3))
end
function Utils.math.matrix4Abs(matrix)
    return Utils.math.matrix4ApplyFuncVector(matrix,Utils.math.vectorAbs)
end

-- works on matrix4 as well, deaugmenting it
function Utils.math.matrix3Abs(matrix)
    return Utils.math.matrix3ApplyFuncVector(matrix,Utils.math.vectorAbs)
end


Utils.assert = {}

---
---@generic T
---@param a? T
---@param b? T
---@param message? any
---@return T
function Utils.assert.equals(a,b,message)
  if a~= b then
    error(("%s: (%s) %s == (%s) %s"):format(tostring(message or "equals assertion failed"),type(a),tostring(a),type(b),tostring(b)))
  end
  return a
end

Utils.parts = {}

---comment
---@param parent ModelPart
---@param name string
---@param parentType string?
---@return ModelPart
function Utils.parts.child(parent,name,parentType)
  return parent[name] or parent:newPart(name,parentType)
end


Utils.tick = {}


---todo

Utils.tick.tick_counter = 0
Utils.tick.frame_counter = 0
--- what objects have seen this tick already
---@package 
Utils.tick.seen = {}

Utils.tick.garbage_collectors = {}

---@package
function Utils.tick.advance_tick()
  Utils.tick.do_gc()
  Utils.tick.tick_counter = Utils.tick.tick_counter + 1
  Utils.tick.frame_counter = 0
  Utils.tick.seen = {}
end
function Utils.tick.advance_frame()
  Utils.tick.frame_counter = Utils.tick.frame_counter + 1
end

events.WORLD_TICK:register(Utils.tick.advance_tick)
events.WORLD_RENDER:register(Utils.tick.advance_frame)

function Utils.tick.frame()
  return Utils.tick.frame_counter
end

function Utils.tick.tick()
  return Utils.tick.tick_counter
end

function Utils.tick.first_frame()
  return Utils.tick.frame_counter == 1
end

---returns whether this is the first time this tick that this function has been called with this object.
---@param obj any
---@return boolean
function Utils.tick.first_frame_for(obj)
  local y = Utils.tick.seen[obj]
  Utils.tick.seen[obj] = true
  return not y
end


---if this key hasn't been checked for a whole tick, the function is called and then removed.
---@generic T
---@param obj T
---@param func fun(t:T):boolean?
function Utils.tick.register_gc(obj,func)
  Utils.tick.garbage_collectors[obj] = func
end

---@package
function Utils.tick.do_gc()
  for key, value in pairs(Utils.tick.garbage_collectors) do
    if not Utils.tick.seen[key] then
      if not value(key) then
        Utils.tick.garbage_collectors[key] = nil
      end
    end
  end
end


function Utils.tick.test_order()

  local evts = {"TICK",
  "WORLD_TICK",
  "RENDER",
  "POST_RENDER",
  "WORLD_RENDER",
  "POST_WORLD_RENDER"}
  
  for index, value in ipairs(evts) do
    events[value]:register(function (...)
      log(Utils.tick.tick(),Utils.tick.frame(),value,...)
    end)
  end


end


Utils.meta = {}

local _first = Utils.table.kmode()
---returns true if this is the first time this function has been called with this object. -ai
---@param obj any
---@return boolean
function Utils.meta.first_for(obj)
  if not _first[obj] then
    _first[obj] = true
    return true
  else
    return false
  end
end

--- logs a message once and suppresses further logs for the same situation.
---@param situation any
---@param ... any
function Utils.meta.log_once(situation,...)
  if Utils.meta.first_for(situation) then
    log(situation,...)
  end
end


-- Utils.tick.test_order()

-- todo: a callback when a value hasn't been seen in a frame


Utils.world = {}


Utils.performance = {}


Utils.performance._init_starts = {}
Utils.performance._init_ends = {}
Utils.performance._init_lengths = {}
Utils.performance._init_current = nil
Utils.performance._init_stack = {}

function Utils.performance.getCurrentInstructions()
  return avatar:getCurrentInstructions()
end

---gets the file this was called from. 
---depth=0=default is the line that calls this function, depth=1 is the line that calls that
---@param depth number?
function Utils.performance.getPosition(depth)
  local error_identifier = "\1\2\2"
  local s,r = pcall(function ()
    error(error_identifier,4 + (depth or 0))
  end)
  local ma = string.match(r --[[@as string]],"(.-)"..error_identifier)
  local section,line = string.match(ma,"^(.-)%:(.-)$")
  -- print("error",s,r,"matched:",ma,"section:",section,"line:",line)
  return section, tonumber(line)
end



-- ---put this at the top of every file that uses requires
-- ---flags the end of the previous file.
-- function Utils.performance.preRequire()

-- end

-- ---put this at the top of every file after requires.
-- function Utils.performance.postRequire()
  
-- end

function Utils.performance.init_start(file)
  assert(file)
  table.insert(Utils.performance._init_stack, file)
  if file then
    Utils.performance._init_starts[file] = Utils.performance.getCurrentInstructions()
  end
end
function Utils.performance.init_finish(file)
  local t = Utils.performance.getCurrentInstructions()
  local file1 = table.remove(Utils.performance._init_stack)
  if file then
    assert(file == file1)
  else
    file = file1
  end
  local old = Utils.performance._init_starts[file]
  -- Utils.performance._init_ends[file] = t
  
  assert(old <= t)
  Utils.performance._init_lengths[file] = (Utils.performance._init_lengths[file] or 0) + t - old
end

-- local _require = require

--- does not work
function Utils.performance.require(modname)
  local o = Utils.performance._init_current
  Utils.performance.init_start(modname)
  require(modname)
  Utils.performance.init_finish(modname)
  Utils.performance.init_start(o)

  return require(modname)
end

-- require = Utils.performance.require

function Utils.performance.report_init_log()
  log("init instructions:",Utils.performance._init_lengths)
end

Utils.performance._timed = {}


---comment
---@param t any
---@param k true|nil
---@return true|nil
function Utils.performance._timed_for(t,k)
    if not k then
      Utils.performance._timed[t] = -Utils.performance.getCurrentInstructions()
      return true -- anything truthy would work
    end
    Utils.performance._timed[t] = Utils.performance._timed[t] + Utils.performance.getCurrentInstructions()
end


--- uses a trick with iterators
--- times the function and records the timing at label when in a for-loop
--[[
```
for _ in Utils.performance.timed_for"label" do
  program()
end  
```
]]
---@param label string
function Utils.performance.timed_for(label)
  return Utils.performance._timed_for, label
end


local INIT_PERFORMANCE_REPORT = false

if INIT_PERFORMANCE_REPORT then
  events.ENTITY_INIT:register(function ()
    Utils.performance.report_init_log()
  end)
end


---fixes an issue with `loadstring`
---@param text string
---@param chunkname? string
---@param env? table
---@return function?
---@return string? error_message
---@nodiscard
function Loadstring(text, chunkname, env)
    return loadstring(text.." ",chunkname,env)
end



return Utils