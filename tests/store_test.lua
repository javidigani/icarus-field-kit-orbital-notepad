-- Tests for the list files and the message format.
package.path = "IcarusVanillaPlus_OrbitalNotepad/Scripts/?.lua;" .. package.path
local Protocol = require("protocol")
local folder = os.tmpname(); os.remove(folder); os.execute("mkdir -p " .. folder .. "/Mod")
local function fresh() package.loaded.store = nil; local s = require("store"); s.folder = folder .. "/Mod"; return s end
local function eq(got, want, what) if got ~= want then error(what .. ": got " .. tostring(got), 2) end end

local r = Protocol.unpackRequest(Protocol.packRequest(3, 7, "a\n\nb"))
eq(r.ticket, 3, "ticket"); eq(r.rev, 7, "rev"); eq(r.text, "a\n\nb", "text")
eq(Protocol.unpackRequest(Protocol.packRequest(3, 7, nil)).text, nil, "only reading")
eq(Protocol.unpackRequest(Protocol.packRequest(3, 7, "")).text, "", "an emptied list")
eq(Protocol.unpackRequest("Iron and copper"), nil, "a real sign"); eq(Protocol.unpackRequest("two\nlines"), nil, "a real sign")
eq(Protocol.unpackAnswer(Protocol.packAnswer(1, 2, "x\ny")).text, "x\ny", "answer")

local s = fresh()
eq(s.everyone:set("P/1", 0, "wood\n"), true, "first write")
eq(s.everyone:set("P/1", 0, "old"), false, "a write based on an old version")
eq(s.everyone:set("P 2", 0, "höhle"), true, "another prospect")
eq(s.everyone:set("P/1", 1, "stone\n\nversion 9\n"), true, "second write")
s = fresh()
eq(s.everyone:get("P/1").text, "stone\n\nversion 9\n", "after a restart"); eq(s.everyone:get("P/1").rev, 2, "version")
eq(s.everyone:get("P 2").text, "höhle", "the other prospect"); eq(s.everyone:get("P3").text, "", "a new prospect")
eq(s.everyone:set("P/1", 2, ""), true, "emptied"); s = fresh(); eq(s.everyone:get("P/1").text, "", "stays empty")

local f = io.open(folder .. "/IcarusVanillaPlus_OrbitalNotepad_list_bad.txt", "wb"); f:write("garbage"); f:close()
eq(pcall(s.everyone.get, s.everyone, "bad"), false, "a damaged file"); eq(pcall(s.everyone.set, s.everyone, "bad", 0, "x"), false, "is not overwritten")
s.everyone:get("P 2"); s.folder = folder .. "/missing/Mod"
eq(pcall(s.everyone.set, s.everyone, "P 2", 1, "x"), false, "a failed write"); eq(s.everyone:get("P 2").text, "höhle", "changes nothing")

-- A player's own tasks are in another file, so both can be on one PC.
s = fresh(); eq(s.mine:get("P/1").text, "", "own tasks are separate"); eq(s.mine:set("P/1", 0, "mine"), true, "own write")
s = fresh(); eq(s.mine:get("P/1").text, "mine", "own tasks after a restart"); eq(s.everyone:get("P/1").text, "", "not in the other list")

-- Lists from earlier versions are moved: from the mod's folder, left by a crash, or named after
-- the mod's earlier folder.
local function put(name, text) local file = io.open(name, "wb"); file:write(text); file:close() end
local function has(name) local file = io.open(name, "rb"); if file then file:close() end; return file ~= nil end
local new, old = folder .. "/IcarusVanillaPlus_OrbitalNotepad_list_M.txt", folder .. "/Mod/list_M.txt"
for _, from in ipairs({ old, old .. ".new", new .. ".new", folder .. "/IcarusOrbitalNotepad_list_M.txt" }) do
    os.remove(new); put(from, "version 4\nwood"); s = fresh()
    eq(s.everyone:get("M").text, "wood", "read from " .. from); eq(has(new), true, "moved out"); eq(has(from), false, "the old one is gone")
    eq(s.everyone:set("M", 4, "stone"), true, "saved after moving"); s = fresh(); eq(s.everyone:get("M").text, "stone", "and read again")
end
put(old, "version 9\nolder"); s = fresh(); eq(s.everyone:get("M").text, "stone", "the kept file wins"); eq(has(old), true, "the other one stays")
put(folder .. "/IcarusVanillaPlus_OrbitalNotepad_list_E.txt.new", ""); eq(s.everyone:get("E").rev, 0, "an empty unfinished file is no list")
os.execute("rm -r " .. folder)
print("store: ok")
