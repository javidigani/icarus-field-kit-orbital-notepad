-- Files that must survive an update of the mod. They lie beside the mod's folder, directly in
-- ue4ss\Mods, so replacing or deleting that folder doesn't touch them. No game calls here.

local Keep = { log = function(_) end }

local MOD = "IcarusOrbitalNotepad"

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
-- old: where earlier versions kept it, inside the mod's folder. It is moved out the first time.
-- A crash while saving can leave only the unfinished file, which has ".new" after its name.
function Keep.find(name, old)
    if exists(name) then return name end
    for _, from in ipairs({ name .. ".new", old, old .. ".new" }) do
        if exists(from, from ~= old) then
            local ok, err = os.rename(from, name)
            if ok then Keep.log("moved " .. from .. " to " .. name); return name end
            Keep.log("could not move " .. from .. ": " .. tostring(err))
            return from
        end
    end
    return nil
end

return Keep
