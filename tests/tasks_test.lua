-- Tests for the task lists, and for what fits on the screen.
package.path = "IcarusVanillaPlus_OrbitalNotepad/Scripts/?.lua;" .. package.path
local Tasks, Notes = require("tasks"), require("notes")
local Hud = require("hud")
local function eq(got, want, what) if got ~= want then error(what .. ": got " .. tostring(got), 2) end end

local list = Tasks.add("", " wood \n\nstone")
eq(list, "[ ] wood\n[ ] stone", "one task per line, no empty ones")
eq(Tasks.add("plain old line", "new"), "[ ] plain old line\n[ ] new", "a list from an earlier version")
eq(Tasks.add("", "[x] typed like a ticked one"), "[ ] [x] typed like a ticked one", "text that looks ticked")
list = Tasks.toggle(list, 2, { label = "stone", done = false })
eq(list, "[ ] wood\n[x] stone", "ticked"); eq(table.concat(Tasks.open(list), "|"), "wood", "open tasks")
eq(Tasks.toggle(list, 2, { label = "stone", done = true }), "[ ] wood\n[ ] stone", "unticked")
eq(Tasks.toggle("[ ] new\n" .. list, 1, { label = "wood", done = false }), "[ ] new\n[x] wood\n[x] stone", "the list moved meanwhile")
eq(Tasks.toggle(list, 1, { label = "gone", done = false }), list, "the task is gone")
eq(Tasks.clearDone(list), "[ ] wood", "ticked ones removed"); eq(Tasks.clearDone("[x] a"), "", "none left")
eq(Tasks.tooLong(("x"):rep(120) .. "\n" .. ("x"):rep(120)), false, "just fits"); eq(Tasks.tooLong(("x"):rep(121)), true, "too long")

-- Two players change the list at the same time.
eq(Notes.merge("[ ] a\n[ ] b", "[x] a\n[ ] b", "[ ] a\n[x] b\n[ ] c"), "[x] a\n[x] b\n[ ] c", "both ticks count")
eq(Notes.merge("[ ] a", "[x] a", "[x] a"), "[x] a", "both ticked the same task")
eq(Notes.merge("[x] a\n[ ] b", "[ ] b", "[x] a\n[x] b"), "[x] b", "one removes ticked tasks, one ticks")

eq(Notes.merge("[ ] a\n[x] b", "[ ] a\n[ ] b", "[x] a\n[x] b"), "[x] a\n[ ] b", "one ticks, one unticks")

local function share(...) return table.concat({ Hud.share(...) }, "+") end
eq(share(2, 3, 8), "2+3", "all fit"); eq(share(20, 20, 8), "4+4", "half each"); eq(share(20, 1, 8), "7+1", "few for everyone")
eq(share(1, 20, 8), "1+7", "few own"); eq(share(0, 20, 8), "0+8", "none own"); eq(share(5, 5, 1), "1+0", "one row")
eq(share(3, 0, 1), "1+0", "one row, own only"); eq(share(0, 3, 1), "0+1", "one row, everyone only")
eq(Hud.shorten("wood"), "wood", "short"); eq(#Hud.shorten(("x"):rep(100)), 73, "cut off")
local cut = Hud.shorten(("x"):rep(69) .. ("ö"):rep(20))
eq(cut, ("x"):rep(69) .. "...", "never half a character")
print("tasks: ok")
