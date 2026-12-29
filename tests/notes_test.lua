-- Tests for the shared text: merging, saving, lost writes and simultaneous edits.
package.path = "IcarusVanillaPlus_OrbitalNotepad/Scripts/?.lua;" .. package.path
local Notes = require("notes")

local function eq(got, want, what)
    if got ~= want then error(what .. ": got " .. tostring(got) .. ", want " .. tostring(want), 2) end
end
-- Without the squares, to keep these short. tasks_test.lua has the ones about ticking.
local function plain(text) return (text:gsub("%[ %] ", "")) end
local function merge(b, m, t) return plain(Notes.merge(b, m, t)) end

eq(merge("a", "b", "a"), "b", "only mine")
eq(merge("a", "a", "b"), "b", "only theirs")
eq(merge("a\nb", "a\nmine\nb", "a\nb\ntheirs"), "a\nmine\nb\ntheirs", "both added")
eq(merge("a\nb\nc", "a\nc", "a\nb\nc\nd"), "a\nc\nd", "I removed, they added")
eq(merge("a\nb\nc", "a\nb\nc\nd", "a\nc"), "a\nc\nd", "they removed, I added")
eq(merge("a\nb", "b", "b\nc"), "b\nc", "both removed the same line")
eq(merge("a", "a\nx", "a\nx\ny"), "a\nx\ny", "both added the same line")
eq(merge("wood", "wood 10", "wood 20"), "wood 10\nwood 20", "both edited one line: keep both")
eq(merge("x\nx\ny", "x\ny", "x\nx\ny\nz"), "x\ny\nz", "one of two equal lines removed")
eq(merge("", "a", "b"), "a\nb", "both wrote into an empty list")

-- A write that arrives.
local sent = {}
local function send(t) sent[#sent + 1] = t end
local n = Notes.new("a")
n.draft = "a\nb"; eq(n:status(), "unsaved", "typed")
n:save(0, send); eq(sent[1], "a\nb", "sent"); eq(n:status(), "saving", "waiting")
n.draft = "a\nb\nc"
n:update("a\nb", 0.5, send); eq(n:status(), "unsaved", "typed during saving"); eq(n.draft, "a\nb\nc", "typing kept")

-- A write that is lost once, then one that never arrives.
sent, n = {}, Notes.new("a")
n.draft = "b"; n:save(0, send)
n:update("a", 1, send); eq(#sent, 1, "still waiting")
n:update("a", 2, send); eq(#sent, 2, "sent again")
n:update("b", 2.5, send); eq(n:status(), "saved", "second try arrived")
sent, n = {}, Notes.new("a")
n.draft = "b"; n:save(0, send)
for t = 1, 60 do n:update("a", t, send) end
eq(#sent, Notes.MAX_TRIES, "gives up"); eq(n:status(), "failed", "says so"); eq(n.draft, "b", "text kept")

-- Someone else saves while I type, and right after my write.
sent, n = {}, Notes.new("a")
n.draft = "a\nmine"; n:update("a\ntheirs", 0, send)
eq(n:status(), "changed_by_other", "told"); eq(n.draft, "a\nmine", "typing kept")
n:save(1, send); eq(plain(sent[1]), "a\nmine\ntheirs", "combined")
n:update("a\nother", 4, send); eq(plain(sent[2]), "a\nmine\nother", "their latest text decides, mine is added back")

-- Too long, and following others.
n = Notes.new("a"); n:update("b", 0, send); eq(n.draft, "b", "follows others")
sent = {}; n.draft = ("x"):rep(Notes.MAX_BYTES + 1); n:save(0, send)
eq(#sent, 0, "too long is not sent"); eq(n:status(), "too_long", "says so")
print("notes: ok")
