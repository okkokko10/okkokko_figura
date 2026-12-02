
local Ccom = require"CreativeCommand.CreativeCommands"


-- display player velocity:
-- !##!
function Ccom.pvec(vector)

    return ('%8.02f : %+8.02f %+8.02f %+8.02f'):format(vector:length(),vector.x,vector.y,vector.z)

    
end
function Ccom.epvec(entity)
    return entity:isLoaded() and Ccom.pvec(entity:getVelocity()*20)
end


---@class WorldAPI
---@field getEntities fun(x1:number,y1:number,z1:number,x2:number,y2:number,z2:number):Entity[]

Ccom.tracking = {}

---comment
---@param center Vector3?
---@param radius number?
---@return Entity[]
function Utils.entity.getEntities(center,radius)
    if not center then
        center = client:getViewer():isLoaded() and client:getViewer():getPos() or vec(0,0,0)
    end
    radius = radius or 1000
    return world.getEntities(center.x - radius,center.y - radius,center.z - radius,center.x + radius,center.y + radius,center.z + radius)
end

---
---@param namePattern string?
---@return string
---@return {[string] : Vector3}
---@return {[string] : Entity}
function Ccom.tracking.trackerVelocities(namePattern)
    namePattern = namePattern or "tracker%s?(.*)"
    
    local radius = 2000
    local entities = Utils.entity.getEntities(nil,radius)
    if not entities then
        return "", {}, {}
    end
    local pretty = {}
    local values = {}
    local entities2 = {}
    for i = 1, #entities do
        local entity = entities[i]
        local name = Ccom.tracking.packageAddress(entity) or entity:getName()
        local matched = string.match(name,namePattern)
        if matched then
            local vel = entity:getVelocity()
            local vel_str = Ccom.pvec(vel*20)
            local pos_str = Ccom.pvec(entity:getPos())
            local str = vel_str .. " | " .. matched .. "\n    | " .. pos_str
            table.insert(pretty,str)
            values[matched] = vel
            entities2[matched] = entity
        end
    end
    return table.concat(pretty,"\n"), values, entities2

    
end

Ccom.tracking.plots = {}
Ccom.tracking.plot_root = models:newPart("PlotRoot", "Skull") --:remove()
Ccom.tracking.plot_root:setPos(0,16,0)
-- Utils.ID.init("Skull",
-- ---comment
-- ---@param s ModelPart
-- function (s)
--     Ccom.tracking.plot_root:moveTo(s)
-- end)
Ccom.tracking.plots_count = 0
Ccom.tracking.plot_loop_width = 32
Ccom.tracking.plot_loop_width_scale = 2
Ccom.tracking.plot_size = 100

local txt = textures:newTexture("plot_sprite",1,1)
txt:fill(0,0,1,1,vec(1,1,1,1))
function Ccom.tracking.newPlot(key)

    local rvec = vec(math.random(),math.random(),math.random())
    local color = vectors.rgbToHex(rvec)
    local plt = Ccom.tracking.plot_root:newPart(key)
    local prefab = plt:newPart("PlotPrefab"):remove()
    prefab:newPart("child")--:newText("text"):setText(toJson{color="#"..color, text = "."})
    prefab.child:newSprite("spr"):texture(txt,1,1):color(rvec)
    plt:newText("name"):setText(key):setAlignment("RIGHT")
    plt:setPos(Ccom.tracking.plots_count * vec(0,0,-0.1))
    -- plt:setPos(Ccom.tracking.plots_count * vec(-48,0,1))
    if Ccom.tracking.plots_count == 0 then
        Rect(vec(0,0,1),vec(Ccom.tracking.plot_loop_width*Ccom.tracking.plot_loop_width_scale,Ccom.tracking.plot_size,16)):setCornerBlockTo(plt:newBlock("border"):block("minecraft:glass"))
    end
    Ccom.tracking.plots[key] = Plot.new(plt,key,prefab,Ccom.tracking.plot_size)
    Ccom.tracking.plots[key].scale = Ccom.tracking.plot_loop_width_scale
    Ccom.tracking.plots_count = Ccom.tracking.plots_count + 1
end

---comment
---@param name string
---@param entity Entity
function Ccom.tracking.parseTrackerComponents(name,entity)
    local vel = entity:getVelocity()
    local pos = entity:getPos()
    local out = {}
    local head, rest = string.match(name,"^([^%:]*)%:(.*)$")
    if not head then
        local p = pos.z % Ccom.tracking.plot_loop_width
        local v = vel.z
        return {{name,v},{name.."pos",p}}
    end

    for v, xyz in string.gmatch(rest,"(v?)([xyz])") do
        local p = pos[xyz]
        p = p % Ccom.tracking.plot_loop_width
        table.insert(out,{head .. xyz,p})
        if v ~= "" then
            table.insert(out,{head .. v .. xyz,vel[xyz]})
        end
    end
    return out

end

function Ccom.tracking.plotEntities(entities)
    
    for key, entity in pairs(entities) do
        ---@cast entity Entity
        local dt = Ccom.tracking.parseTrackerComponents(key,entity)
        for index, value in ipairs(dt) do
            local k = value[1]
            local v = value[2]
            if not Ccom.tracking.plots[k] then
                Ccom.tracking.newPlot(k)
            end
            Ccom.tracking.plots[k]:write(v)

        end
    end
    return entities
end

function Ccom.tracking.plotTrackerVelocities(namePattern)
    
    local pretty, values, entities = Ccom.tracking.trackerVelocities(namePattern)
    
    if not Utils.tick.first_frame_for("plotTrackerVelocities_" .. (namePattern or "")) then
        return pretty
    end
    Ccom.tracking.plotEntities(entities)


    return pretty
end



---@alias NBT.package.Box 
---| {id : string, count : number, components : {["create:package_contents"] : {[number] : {item : {id : string, count : number}, slot : number}}, ["create:package_order_data"] : {order_id : number, is_final_link : number, fragment_index : number, is_final : number, link_index : number, order_context : {ordered_crafts : {}, ordered_stacks : {entries : {[number] : {item_stack : {id : string, count : number}, count : number}}}}}, ["create:package_address"] : string}}
---| {id : string, count : number, components : { ["create:package_contents"] : {[number] : {item : {id : string, count : number}, slot : number}}}}

---comment
---@param entity Entity
function Ccom.tracking.packageAddress(entity)
    if entity:getType() ~= "create:package" then
        return
    end
    ---@type {Box : NBT.package.Box}
    local nbt = entity:getNbt()
    local address = ((nbt.Box or {}).components or {})["create:package_address"]
    return address
end

-- !#Ccom.epvec(player)#! | Player !#"\10"#!!#Ccom.epvec(world.getEntity("e17a6299-5fb5-400a-be6c-837769f7e7e9"))#! | Sail 1!#"\10"#!!#Ccom.epvec(world.getEntity("c079dd3f-70f7-4e6d-afa1-dd9ae28890d5"))#! | Hull
-- !#Ccom.epvec(world.getEntity("e17a6299-5fb5-400a-be6c-837769f7e7e9"))#! | Sail 1!#"\10"#!!#Ccom.epvec(world.getEntity("c079dd3f-70f7-4e6d-afa1-dd9ae28890d5"))#! | Hull

-- !#Ccom.tracking.plotTrackerVelocities()#!



--- idea: the torsion spring sets the next one to return fast as it passes the middle

--[[


!#Ccom.epvec(world.getEntity("c079dd3f-70f7-4e6d-afa1-dd9ae28890d5"))#! | Hull !#"\10"#!!#Ccom.epvec(world.getEntity("e17a6299-5fb5-400a-be6c-837769f7e7e9"))#! | Sail 1!#"\10"#!Sail 1 Angle: !#math.floor(world.getBlockState(20481034,129,20509704 ):getEntityData().TorsionSpringOutput.Angle)#!
]]