-- Files that must survive an update of the mod. They lie beside the mod's folder, directly in
-- ue4ss\Mods, so replacing or deleting that folder doesn't touch them. No game calls here.

local Keep = { log = function(_) end }

local MOD = "IcarusFieldKit_OrbitalNotepad"
local OLD_MODS = { "IcarusVanillaPlus_OrbitalNotepad", "IcarusOrbitalNotepad" }     -- the folder's names in earlier versions, the latest first

-- The full name of a kept file. folder: the mod's own folder.
function Keep.path(folder, name)
    return (folder:match("^(.*[/\\])[^/\\]+$") or "") .. MOD .. "_" .. name
end

local function exists(name, filled)
    local file = io.open(name, "rb")
    if not file then return false end
    local size = file:seek("end")
    file:close()
    return not filled or size > 0
end

-- Where to read a kept file from, or nil when there is none yet.
-- old: where earlier versions kept it, inside the mod's folder. Those versions could also have
-- another folder name. The file is moved to its new place the first time.
-- A crash while saving can leave only the unfinished file, which has ".new" after its name.
function Keep.find(name, old)
    if exists(name) then return name end
    local mods, file = name:match("^(.*)" .. MOD .. "_([^/\\]+)$")
    local places = { name .. ".new" }
    local function add(place)
        places[#places + 1] = place
        places[#places + 1] = place .. ".new"
    end
    for _, mod in ipairs(OLD_MODS) do add(mods .. mod .. "_" .. file) end
    if old then add(old) end
    for _, mod in ipairs(OLD_MODS) do add(mods .. mod .. "/" .. file) end
    for _, from in ipairs(places) do
        if exists(from, from:sub(-4) == ".new") then
            local ok, err = os.rename(from, name)
            if ok then Keep.log("moved " .. from .. " to " .. name); return name end
            Keep.log("could not move " .. from .. ": " .. tostring(err))
            return from
        end
    end
    return nil
end

return Keep
