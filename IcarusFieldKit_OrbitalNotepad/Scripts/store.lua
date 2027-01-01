-- The task lists of each prospect, each in its own file in ue4ss\Mods (keep.lua). The tasks for
-- everyone are on the server in ..._list_<prospect>.txt, and a player's own tasks are on their PC
-- in ..._my_list_<prospect>.txt. The first line holds the version, the rest is the text (tasks.lua).
-- No game calls here.

local Keep = require("keep")

local Store = { log = function(_) end, folder = "." }
local Lists = {}
Lists.__index = Lists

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

function Lists:fileName(prospect)
    local name = self.prefix .. prospect:gsub("[^%w_-]", "_") .. ".txt"
    return Keep.path(Store.folder, name), Store.folder .. "/" .. name
end

-- The list of a prospect: { rev, text }.
function Lists:get(prospect)
    if not self.lists[prospect] then self.lists[prospect] = load(self:fileName(prospect)) end
    return self.lists[prospect]
end

-- Stores a text, unless someone else changed the list since version rev.
function Lists:set(prospect, rev, text)
    local list = self:get(prospect)
    if rev ~= list.rev or text == list.text then return false end
    local name = self:fileName(prospect)
    save(name, rev + 1, text)
    list.rev, list.text = rev + 1, text
    return true
end

local function lists(prefix) return setmetatable({ prefix = prefix, lists = {} }, Lists) end
Store.everyone, Store.mine = lists("list_"), lists("my_list_")

return Store
