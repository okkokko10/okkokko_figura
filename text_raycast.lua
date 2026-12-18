


local debugpart = models:newPart("hitdebug","WORLD")

local dtext = debugpart:newPart("billboard","BILLBOARD"):newText("text")
local dbox = models:newPart("hitboxx","WORLD"):newPart("hb")
local dit = dbox:newItem("a"):setItem("red_stained_glass")

Utils.ID.field.dbox = dbox

local text_cursor = models:newPart("text_cursor"):remove()
text_cursor:newItem("glass"):setItem("red_wool"):setScale(2/PS)
Utils.ID.field.text_cursor = text_cursor


local DEBUG = false

---comment
---@param modelPart ModelPart
---@param text unknown
---@param origin Vector
---@param direction Vector
local function text_raycast(modelPart,text,origin,direction,height)
    
    local text_matrix = text:getPositionMatrix()
    local cm = Conversion.ComposedMatrix(modelPart,text_matrix)

    ---@type string?
    local tx = text:getText()
    if not tx then return end

    local hx,hy = client.getTextDimensions(tx):unpack()

    local rect = Rect(vec(0,-hy,0),vec(hx,0,1))

    local offset = ({CENTER=vec(-hx/2,0,0),RIGHT=vec(0,0,0),LEFT=vec(-hx,0,0)})[text:getAlignment()]

    -- if text:getAlignment() ~= "LEFT" then
    --     rect = rect + vec(-hx/2,0,0)
    -- end
    rect = rect + offset



    local hi = Hitbox:create(cm,rect)

    -- local q = Conversion.toMatrix(cm)
    -- dbox:setMatrix(q*PS)
    -- log(q)
    -- rect:setCenteredItemTo(dit)



    local epos = origin + direction*1000
    local ou = (hi:raycastOriented(origin,epos,1))
    if ou then
        -- log(ou)
        if DEBUG then
            
            AnchorAffix.direct.part_alter(text_cursor,modelPart,text_matrix * matrices.translate4(ou.localPos))
            -- debugpart:setPos(PS*ou.globalPos)
            -- local selectedText = strings[math.ceil(ou.localPos.y/(-10))]
            -- dtext:setText(tostring(math.ceil(ou.localPos.y/(-10))).." "..tostring(ou.localPos/vec(1,-10,1)))
            
        end
        Invoke:setVariable("!SelectedRow",math.ceil(ou.localPos.y/(-10)))
    else
        Invoke:setVariable("!SelectedRow",nil)
        if DEBUG then
            
            AnchorAffix.direct.part_alter(text_cursor,Positioning.parts.Disabled)
            
        end
    end



end


-- if host:isHost() then
    
events.TICK:register(function (dir)
    local part = Utils.ID.field.ChatText.billboard
    local text = part:getTask("text")

    local origin = client.getCameraPos()
    local direction = client.getCameraDir()

    local p = text_raycast(part,text,origin,direction)

end)

-- end