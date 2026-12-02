-- planned. not working.

TextHier = {}
TextHier.__index = TextHier

TextHier.types = {}


function TextHier:new(data,parent)
    local q = TextHier.types[data.type]
    if q then
        return setmetatable({data=data,parent = parent}, q)
    end
    return setmetatable({data=data,parent = parent}, self)
end

function TextHier:makeSubtype(tbl)
    self.__index = self
    return setmetatable(tbl or {},self)
end


---comment
---@return ModelPart
function TextHier.getPart(o)
    error()
end

---@return ModelPart
function TextHier.createPart(o)
    error()
end


TextHier.types.Base = TextHier:makeSubtype{}

TextHier.types.BaseParent = TextHier.types.Base:makeSubtype()

function TextHier.types.Base:onInit()
    
end

function TextHier:fullInit()
    
    local part = TextHier.createPart(self)
    self:onInit()
end


function TextHier.types.BaseParent:onInit()
    self.children = {}
    for key, value in pairs(self.data.children) do
        self.children[key] = TextHier:new(value,self)
        self.children[key]:fullInit()
    end

end

