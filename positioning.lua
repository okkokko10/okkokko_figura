


---@class ModelPart : HasGetSetScalePos

-- -@field newPart fun(...): ModelPart
-- -@field [string] any|(fun(...):ModelPart)|fun(...):any
-- -@field ["moveTo"|"setMatrix"|"setPos"|"setRot"|"setScale"] fun(...): ModelPart
-- -@field partToWorldMatrix fun(self:self):Matrix

---@alias RenderFunction fun(delta:number,ctx:string,part:ModelPart)
---@alias PreRenderFunction RenderFunction
---@alias MidRenderFunction RenderFunction
---@alias PostRenderFunction RenderFunction

----@class FloatingPosition
----@field part ModelPart
Positioning = {}



---@package
Positioning._isActive = Utils.table.kmode()

---returns true if during the last render this part successfully adjusted itself.
---returns false if it failed
---returns nil if it has not yet run a Positioning function/does not have Positioning
---@param part IDS<ModelPart>
---@return boolean|nil
function Positioning.isActive(part)
    return Positioning._isActive[Utils.ID.materialize(part)]
end

---returns true if the part has run a Positioning function
---@param part IDS<ModelPart>
---@return boolean|nil
function Positioning.isManaged(part)
    return Positioning.isActive(part) ~= nil
end


---@package
Positioning._ephemeral = Utils.table.kmode()

---when this part is inactive, it is removed
---@param part ModelPart?
function Positioning.setEphemeral(part)
    if part then
        Positioning._ephemeral[part] = true
        return part
    end
end

function Positioning.ephemeral_remove(part)
    if Positioning._ephemeral[part] then
        Positioning._ephemeral[part] = nil
        Utils.ID.clear(part)
        part:remove()
    end
end

---@package
---@param part ModelPart
---@param status boolean
---@return nil
function Positioning.setActive(part,status)
    Positioning._isActive[part] = status
    if not status then
        Positioning.ephemeral_remove(part)
    end
end



Positioning.functions = {}


local function materializeEntity(entity)
    if type(entity) == "string" then
        local s, e = pcall(world.getEntity,entity)
        local ent = (s and e) or (world.getPlayers())[entity]
        if ent then
            return ent, ent:isLoaded()
        else
            return nil, false
        end
    else
        return nil, entity:isLoaded()
    end

end

--- in preRender, as a root World part.
---@param entity Entity
---@param followRot nil|number|"eyes"|"body"
---@return PreRenderFunction
function Positioning.functions.followEntity(entity,followRot)
    if followRot == "eyes" then
        return Positioning.functions.followEntityEyes(entity)
    end
    return function(delta, ctx, part)

        local ent, t = materializeEntity(entity)
        if ent then entity = ent end
        if not t then return Positioning.setActive(part,false) end
        -- root:setPreRender(function (delta,ctx,part) part:setPos(16*(player:getPos(delta))) end)
        local b = Utils.Sublevel.sableSublevelToWorld(entity:getPos(delta))
        if b then
            part:setPos(PS*b)
        end
        if followRot then
            if (followRot == "body") then
                local a = entity:getBodyYaw(delta)
                if a then
                    part:setRot( 0,-a)
                end
            else
                local rot = entity:getRot(delta)
                if rot then
                    part:setRot( (followRot == 2) and rot.x or 0,-rot.y)
                end
            end
            
        end
        Positioning.setActive(part,true)
    end
end

ENTITY_FOLLOWING_Y = 100


--- in preRender, as a root World part.
---@return PreRenderFunction
function Positioning.functions.followPlayerXZ()

    return function(delta, ctx, part)

        local ent = player
        if not player:isLoaded() then  
            Positioning.setActive(part,false)
            return end
        -- root:setPreRender(function (delta,ctx,part) part:setPos(16*(player:getPos(delta))) end)
        local b = Utils.Sublevel.sableSublevelToWorld(player:getPos(delta))
        if b then
            local qq = b.x_z + vec(0,ENTITY_FOLLOWING_Y,0)
            part:setPos(PS*qq)
        end
        Positioning.setActive(part,true)
    end
end


--- in preRender, as a root World part.
---@param entity Entity
---@return PreRenderFunction
function Positioning.functions.followEntityEyes(entity)
    return function(delta, ctx, part)

        local ent, t = materializeEntity(entity)
        if ent then entity = ent end
        if not t then return Positioning.setActive(part,false) end

        local eyePos = Utils.entity.entityEyePos(entity,delta)
        if eyePos then
            part:setPos(PS*(eyePos))
        end
        local rot = entity:getRot(delta)
        if rot then
            part:setRot(rot.x,-rot.y)
        end
        Positioning.setActive(part,true)
    end
end


--- in preRender, as a root World part.
---@param entity Entity
---@param followRot nil|number|"eyes"|"body"
---@return PreRenderFunction
function Positioning.functions.followEntityRot(entity,followRot)
    if followRot == "eyes" then
        return Positioning.functions.followEntityEyes(entity)
    end
    return function(delta, ctx, part)

        local ent, t = materializeEntity(entity)
        if ent then entity = ent end
        if not t then return Positioning.setActive(part,false) end
        
        if (followRot == "body") then
            local a = entity:getBodyYaw(delta)
            if a then
                part:setRot( 0,-a)
            end
        else
            local rot = entity:getRot(delta)
            if rot then
                part:setRot( (followRot == 2) and rot.x or 0,-rot.y)
            end
        end
            
        
        Positioning.setActive(part,true)
    end
end




---@param entity Entity
---@return PreRenderFunction
function Positioning.functions.followEntityGeneral(entity)
    return function(delta, ctx, part)

        local ent, t = materializeEntity(entity)
        if ent then entity = ent end
        if not t then return Positioning.setActive(part,false) end
        local wtpm = part:getParent():partToWorldMatrix():invert()
        local epos = entity:getPos(delta)
        part:setPos(wtpm:apply(epos))
        Positioning.setActive(part,true)
    end
end

---@type PreRenderFunction
function Positioning.functions._worldRotation(delta, ctx, part)
    local ptwm = part:getParent():partToWorldMatrix()
    local rot = ptwm:deaugmented():scale(PS):invert()
    part:setMatrix(rot:augmented())
    Positioning.setActive(part,true)
end

---@type PreRenderFunction
function Positioning.functions._worldOrigin(delta, ctx, part)
    local ptwm = part:getParent():partToWorldMatrix()
    local rot = ptwm:inverted() * Utils.conversion.uninitializedPtwm
    part:setMatrix(rot)
    -- log(delta,ctx,part,ptwm,rot)
    Positioning.setActive(part,true)
end

--- makes it so part:partToWorldMatrix() has identity rotation (up to floating point error) and is positioned at the parent.
---@return PreRenderFunction
function Positioning.functions.worldRotation()
    return Positioning.functions._worldRotation
end

---@class LerpMatrix
---@field old Matrix4?
---@field current Matrix4
---@field loaded boolean?

---@type {[Vector] : LerpMatrix}
Positioning._CoordinateMatrices = {}


--- moves to the position. moves with sublevels.
--- lerps matrices, which is not ideal.
---@return fun() world_tick_function
---@return PreRenderFunction
---@return LerpMatrix coordinateMatrix
function Positioning.functions.coordinate(pos)
    -- local matri = matrices.mat4()
    -- local oldMatri = matri
    -- local loaded = false
    if not Positioning._CoordinateMatrices[pos] then
        Positioning._CoordinateMatrices[pos] = {current = matrices.mat4()}
    end
    return function()
        local cm = Positioning._CoordinateMatrices[pos]
        cm.old = cm.current
        cm.current, cm.loaded = Utils.Sublevel.sublevelPositionMatrix(pos)
        if not cm.loaded then
            cm.current = cm.old
        end
    end, function (delta, ctx, part)
        local cm = Positioning._CoordinateMatrices[pos]
        if cm and cm.loaded then
            local mat = math.lerp(cm.old or cm.current,cm.current,delta)
            part:setMatrix(mat)
            Positioning.setActive(part,true)
        else
            Positioning.setActive(part,false)
        end
    end,Positioning._CoordinateMatrices[pos]
end



Positioning.make = {}



---@param pos Vector3
---@param name string?
---@param parent ModelPart? defaults to `models`
---@return ModelPart
---@return LerpMatrix coordinateMatrix
function Positioning.make.coordinateFollower(pos,name,parent)
    local nm = name or ("follows " ..Utils.vectorString(pos))
    local onTick, onPreRender,coordinateMatrix = Positioning.functions.coordinate(pos)
    local tick_name = "tick_coordinate_" .. tostring(pos)
    if events.WORLD_TICK:getRegisteredCount(tick_name) == 0 then
        events.WORLD_TICK:register(onTick,tick_name)
    end
    return (parent or models):newPart(nm)
        :setPreRender(onPreRender), coordinateMatrix
end


---comment
---@param entity Entity
---@param name any
---@param followRot nil|number|"eyes"|"body"
---@param onlyRot boolean?
---@return ModelPart
function Positioning.make.entityFollower(entity,name,followRot,onlyRot)
    return models:newPart(name or entity:getUUID(),"World")
            :setPreRender((onlyRot and Positioning.functions.followEntityRot or Positioning.functions.followEntity)(entity,followRot))
end

--- common parts
Positioning.parts = {
    World = models:newPart("World","World"),
}

Utils.conversion = {}
--- a ptwm that hasn't been updated yet.
Utils.conversion.uninitializedPtwm = models.World:partToWorldMatrix()
-- assert(Utils.conversion.uninitializedPtwm == matrices.scale4(1/16))

--- returns nil if the ptwm is the same as an uninitialized one. 
--- warning: this will return nil for models.World
---@param part ModelPart
---@return Matrix?
function Utils.conversion.initializedPtwm(part)
    local ptwm = part:partToWorldMatrix()
    if ptwm == Utils.conversion.uninitializedPtwm then
        -- if part:getParentType() == "World" then
        --     return Utils.conversion.uninitializedPtwm * part:getPositionMatrix()
        -- end
        return nil
    end
    return ptwm
end

--- equal to matrices.scale4(16)
Utils.conversion.worldToVoxelMatrix = models.World:partToWorldMatrix():inverted()
if host:isHost() then Utils.assert.equals(Utils.conversion.worldToVoxelMatrix,matrices.scale4(16)) end

--- after calling
--- `p:setParentType("World"):setMatrix(Utils.conversion.ptwmToWorldPartMatrix(ptwm))`
--- `p:partToWorldMatrix() == ptwm` once it updates.
function Utils.conversion.ptwmToWorldPartMatrix(ptwm)
    return Utils.conversion.worldToVoxelMatrix * ptwm
end
--- is just vector*16
function Utils.conversion.posToWorldPart(vector)
    return Utils.conversion.worldToVoxelMatrix:apply(vector)
end

Utils.ID.field.FollowMe = (models:newPart("player root","World"))

Positioning.parts.PlayerFollowerEyes = Positioning.make.entityFollower(require"playerValues","PlayerFollowerEyes","eyes"):moveTo(Utils.ID.field.FollowMe)
Positioning.parts.PlayerFollower = Positioning.make.entityFollower(require"playerValues","PlayerFollower"):moveTo(Utils.ID.field.FollowMe)
Positioning.parts.PlayerFollowerYaw = Positioning.make.entityFollower(require"playerValues","PlayerFollowerYaw",1):moveTo(Utils.ID.field.FollowMe)
Positioning.parts.PlayerFollowerFull = Positioning.make.entityFollower(require"playerValues","PlayerFollowerFull",2):moveTo(Utils.ID.field.FollowMe)
Positioning.parts.PlayerFollowerBody = Positioning.make.entityFollower(require"playerValues","PlayerFollowerBody","body"):moveTo(Utils.ID.field.FollowMe)
Positioning.parts.PlayerFollowerPlane = models:newPart("PlayerFollowerPlane","World")
            :setPreRender(Positioning.functions.followPlayerXZ()):moveTo(Utils.ID.field.FollowMe)



Positioning.parts.Disabled = Utils.ID.field.FollowMe:newPart("Disabled"):setVisible(false)

Positioning.parts.MyBase = Positioning.parts.Disabled:newPart("MyBase"):setPos(0,PS*3,0)



for key, value in pairs(Positioning.parts) do
    Utils.ID.set(value,key)
end



-- returns parent[name].main
function Positioning.make.absoluteRot(name,parent)
    return (parent or models):newPart(name)
        :setPreRender( Positioning.functions.worldRotation() )
end
function Positioning.make.absoluteOrigin(name,parent)
    return (parent or models):newPart(name)
        :setPreRender( Positioning.functions._worldOrigin )
end

--- todo: these should be unselectable in the grab UI

require"redo.GrabAttributes"
GrabAttributes.pl.unselectable = true
Utils.ID.field.pl = (models:newPart("player root","World"))



function Positioning.make.playerNameFollower(name,...)
    return Positioning.make.entityFollower(name,"PlayerFollower_"..name,...):moveTo(Utils.ID.field.pl)
end
Utils.registerIDConstructor("pl",Positioning.make.playerNameFollower)

function Positioning.make.playerNameFollowerEyes(name)
    return Positioning.make.playerNameFollower(name,"eyes")
end
Utils.registerIDConstructor("ple",Positioning.make.playerNameFollowerEyes)


GrabAttributes.c.unselectable = true
Utils.ID.field.c = (models:newPart("player root","World"))

Utils.registerIDConstructor("c",function (arg)
    local _, _, x, y, z =  string.find(arg,"^%s*(%S*)%s*(%S*)%s*(%S*)%s*$")
    x = tonumber(x)
    y = tonumber(y)
    z = tonumber(z)
    if x and y and z then
        return Positioning.make.coordinateFollower(vec(x,y,z)):moveTo(Utils.ID.field.c)
    end


end)


---returns a ID'd ModelPart tracking the input
---@param input any
---@param extra any?
---@return ModelPart?
---@return string?
function Positioning.constructID(input,extra)
    local id
    if Utils.entity.isEntity(input) then
        if string.find(extra,"eyes",nil,true) then
            id = "!ple:".. input:getUUID()
        else
            id = "!pl:".. input:getUUID()
        end
    end
    if type(input) == "Vector3" then
        id = "!c:".. Utils.vectorString(input)
    end
    if not id then
        error("unimplemented: " .. type(input))
    end
    return Utils.ID.from(id),id


end



---returns the same each time.
---@param parent ModelPart
---@param name string?
---@return ModelPart
function Positioning.make.WorldChild(parent,name)
    name = name or "WChild"
    return parent[name] or Positioning.make.absoluteOrigin(name,parent)
end