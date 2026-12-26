-- Tests for the list files and the message format.
package.path = "IcarusOrbitalNotepad/Scripts/?.lua;" .. package.path
local Protocol = require("protocol")
local folder = os.tmpname(); os.remove(folder); os.execute("mkdir " .. folder)
local function fresh() package.loaded.store = nil; local s = require("store"); s.folder = folder; return s end
local function eq(got, want, what) if got ~= want then error(what .. ": got " .. tostring(got), 2) end end

local r = Protocol.unpackRequest(Protocol.packRequest(3, 7, "a\n\nb"))
eq(r.ticket, 3, "ticket"); eq(r.rev, 7, "rev"); eq(r.text, "a\n\nb", "text")
eq(Protocol.unpackRequest(Protocol.packRequest(3, 7, nil)).text, nil, "only reading")
eq(Protocol.unpackRequest(Protocol.packRequest(3, 7, "")).text, "", "an emptied list")
eq(Protocol.unpackRequest("Iron and copper"), nil, "a real sign"); eq(Protocol.unpackRequest("two\nlines"), nil, "a real sign")
eq(Protocol.unpackAnswer(Protocol.packAnswer(1, 2, "x\ny")).text, "x\ny", "answer")

local s = fresh()
eq(s.set("P/1", 0, "wood\n"), true, "first write")
eq(s.set("P/1", 0, "old"), false, "a write based on an old version")
eq(s.set("P 2", 0, "höhle"), true, "another prospect")
eq(s.set("P/1", 1, "stone\n\nversion 9\n"), true, "second write")
s = fresh()
eq(s.get("P/1").text, "stone\n\nversion 9\n", "after a restart"); eq(s.get("P/1").rev, 2, "version")
eq(s.get("P 2").text, "höhle", "the other prospect"); eq(s.get("P3").text, "", "a new prospect")
eq(s.set("P/1", 2, ""), true, "emptied"); s = fresh(); eq(s.get("P/1").text, "", "stays empty")

local f = io.open(folder .. "/list_bad.txt", "wb"); f:write("garbage"); f:close()
eq(pcall(s.get, "bad"), false, "a damaged file"); eq(pcall(s.set, "bad", 0, "x"), false, "is not overwritten")
s.get("P 2"); s.folder = folder .. "/missing"
eq(pcall(s.set, "P 2", 1, "x"), false, "a failed write"); eq(s.get("P 2").text, "höhle", "changes nothing")
os.execute("rm -r " .. folder)
print("store: ok")
