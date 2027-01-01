-- The tasks for everyone, as text (tasks.lua), and the changes that are not saved yet. No game calls here, so it can be tested alone.
-- The server refuses a write when another player changed the list first, so every write is
-- checked against the server's next answer, combined with the other change and sent again.

local Protocol = require("protocol")
local Tasks = require("tasks")

local Notes = {
    MAX_BYTES = Protocol.MAX_BYTES,
    ACK_SECONDS = 2,        -- how long to wait for a write to show up
    MAX_TRIES = 5,
}

local function counts(list)
    local n = {}
    for _, line in ipairs(list) do n[line] = (n[line] or 0) + 1 end
    return n
end

-- Combines two changed copies of the same labels: a label that either side removed is gone,
-- and a label that either side added is kept, after the one it followed. Changes `result`,
-- which is their copy.
local function combine(baseLines, myLines, result)
    local inBase, inMine, inTheirs = counts(baseLines), counts(myLines), counts(result)

    for line, n in pairs(inBase) do
        local removed = n - (inMine[line] or 0)
        -- What they removed as well must not be removed twice.
        removed = removed - math.max(0, n - (inTheirs[line] or 0))
        for i = #result, 1, -1 do
            if removed <= 0 then break end
            if result[i] == line then table.remove(result, i); removed = removed - 1 end
        end
    end

    local toAdd = {}
    for line, n in pairs(inMine) do
        local added = n - (inBase[line] or 0)
        toAdd[line] = added - math.max(0, (inTheirs[line] or 0) - (inBase[line] or 0))
    end
    local at = 0   -- where the previous one of my lines sits in the result
    for _, line in ipairs(myLines) do
        if (toAdd[line] or 0) > 0 then
            toAdd[line] = toAdd[line] - 1
            at = at + 1
            table.insert(result, at, line)
        else
            for i = at + 1, #result do
                if result[i] == line then at = i; break end
            end
        end
    end
end

local function labels(list)
    local result = {}
    for i, task in ipairs(list) do result[i] = task.label end
    return result
end

-- Whether each task is ticked. Tasks with the same label are told apart by their order.
local function ticks(list)
    local seen, done = {}, {}
    for _, task in ipairs(list) do
        seen[task.label] = (seen[task.label] or 0) + 1
        done[task.label .. "\n" .. seen[task.label]] = task.done
    end
    return done
end

-- Combines two changed copies of the same list. Someone who ticked or unticked a task has the
-- say about it, and a task that someone else didn't touch stays as it is.
function Notes.merge(base, mine, theirs)
    if theirs == base or theirs == mine then return mine end
    if mine == base then return theirs end
    local baseList, myList, theirList = Tasks.parse(base), Tasks.parse(mine), Tasks.parse(theirs)
    local result = labels(theirList)
    combine(labels(baseList), labels(myList), result)

    local before, my, their = ticks(baseList), ticks(myList), ticks(theirList)
    local seen, list = {}, {}
    for i, label in ipairs(result) do
        seen[label] = (seen[label] or 0) + 1
        local key = label .. "\n" .. seen[label]
        local done = their[key]
        if done == nil or (my[key] ~= nil and my[key] ~= before[key]) then done = my[key] end
        list[i] = { label = label, done = done == true }
    end
    return Tasks.write(list)
end

local Note = {}
Note.__index = Note

function Notes.new(shared)
    return setmetatable({ base = shared, draft = shared, shared = shared, sending = nil, failed = false }, Note)
end

function Note:dirty() return self.draft ~= self.base end
function Note:tooLong() return #self.draft > Notes.MAX_BYTES end

-- shared: the last text from the server. send(text): asks the server to store a text.
function Note:update(shared, now, send)
    self.shared = shared
    local s = self.sending
    if s then
        if shared == s.text then
            -- Stored. Anything typed since then stays as a new unsaved change.
            self.base, self.sending, self.failed = shared, nil, false
        elseif now - s.at >= Notes.ACK_SECONDS then
            if s.tries >= Notes.MAX_TRIES then
                self.sending, self.failed = nil, true
            else
                self:write(now, send, s.tries + 1)
            end
        end
    elseif shared ~= self.base and not self:dirty() then
        self.base, self.draft = shared, shared
    end
end

-- Stores the draft, together with what others changed meanwhile.
function Note:save(now, send)
    if self.sending or not self:dirty() or self:tooLong() then return end
    self:write(now, send, 1)
end

function Note:write(now, send, tries)
    local merged = Notes.merge(self.base, self.draft, self.shared)
    self.base, self.draft = self.shared, merged
    if merged == self.shared then self.sending = nil; return end
    if #merged > Notes.MAX_BYTES then self.sending = nil; return end
    self.sending, self.failed = { text = merged, at = now, tries = tries }, false
    send(merged)
end

function Note:status()
    if self:tooLong() then return "too_long" end
    if self.sending then return "saving" end
    if self.failed and self:dirty() then return "failed" end
    if self:dirty() then return self.shared ~= self.base and "changed_by_other" or "unsaved" end
    return "saved"
end

return Notes
