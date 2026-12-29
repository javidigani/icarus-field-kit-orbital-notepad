-- One list for each prospect, each in its own file: IcarusVanillaPlus_OrbitalNotepad_list_<prospect>.txt in
-- ue4ss\Mods on the server (keep.lua). The first line holds the version, the rest is the text. No game calls here.

local Keep = require("keep")

local Store = { log = function(_) end, folder = "." }

local lists = {}            -- { rev, text } by prospect

local function load(name, old)
    name = Keep.find(name, old) or name
    local file = io.open(name, "rb")
    if not file then return { rev = 0, text = "" } end      -- nothing was written yet
    local data = file:read("a")
    file:close()
    local rev, text = data:match("^version (%d+)\r?\n(.*)$")
    if not rev then error("the list file is damaged, not touching it: " .. name) end
    Store.log("list loaded, version " .. rev .. ", " .. #text .. " bytes")
    return { rev = tonumber(rev), text = (text:gsub("\r\n?", "\n")) }
end

-- Writes a new file first, so a crash halfway can't damage the old one.
local function save(name, rev, text)
    local file, err = io.open(name .. ".new", "wb")
    if not file then error("cannot write the list: " .. tostring(err)) end
    file:write("version ", rev, "\n", text)
    file:close()
    os.remove(name)
    local ok, renameError = os.rename(name .. ".new", name)
    if not ok then error("cannot replace the list file: " .. tostring(renameError)) end
end

local function fileName(prospect)
    local name = "list_" .. prospect:gsub("[^%w_-]", "_") .. ".txt"
    return Keep.path(Store.folder, name), Store.folder .. "/" .. name
end

-- The list of a prospect: { rev, text }.
function Store.get(prospect)
    if not lists[prospect] then lists[prospect] = load(fileName(prospect)) end
    return lists[prospect]
end

-- Stores a text, unless someone else changed the list since version rev.
function Store.set(prospect, rev, text)
    local list = Store.get(prospect)
    if rev ~= list.rev or text == list.text then return false end
    local name = fileName(prospect)
    save(name, rev + 1, text)
    list.rev, list.text = rev + 1, text
    return true
end

return Store
