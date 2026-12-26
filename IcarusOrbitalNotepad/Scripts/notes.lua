-- The shared text and its unsaved changes. No game calls here, so it can be tested alone.
-- The server refuses a write when another player changed the list first, so every write is
-- checked against the server's next answer, combined with the other change and sent again.

local Protocol = require("protocol")

local Notes = {
    MAX_BYTES = Protocol.MAX_BYTES,
    ACK_SECONDS = 2,        -- how long to wait for a write to show up
    MAX_TRIES = 5,
}

local function lines(text)
    local list = {}
    if text == "" then return list end
    for line in (text .. "\n"):gmatch("(.-)\n") do list[#list + 1] = line end
    return list
end

local function counts(list)
    local n = {}
    for _, line in ipairs(list) do n[line] = (n[line] or 0) + 1 end
    return n
end

-- Combines two edits of the same text, line by line: a line that either side removed is gone,
-- and a line that either side added is kept, after the line it followed.
function Notes.merge(base, mine, theirs)
    if theirs == base or theirs == mine then return mine end
    if mine == base then return theirs end
    local baseLines, myLines, result = lines(base), lines(mine), lines(theirs)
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
    return table.concat(result, "\n")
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
