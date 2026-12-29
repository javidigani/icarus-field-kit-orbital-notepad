-- Tests for the !todo command: what counts as the command, and how a list is split into pages.
package.path = "IcarusVanillaPlus_OrbitalNotepad/Scripts/?.lua;" .. package.path
local Chat = require("chat")
local function eq(got, want, what) if got ~= want then error(what .. ": got " .. tostring(got), 2) end end
local function answer(text, page) return table.concat(Chat.answer(text, page), "|") end

eq(Chat.parse("!todo"), 1, "plain"); eq(Chat.parse(" !ToDo "), 1, "spaces and capitals")
eq(Chat.parse("!todo 3"), 3, "page"); eq(Chat.parse("!todo 0"), 1, "page 0")
eq(Chat.parse("!todo " .. ("9"):rep(40)), 1, "a silly number")
for _, other in ipairs({ "", "todo", "!todos", "!todo3", "!todo wood", "see !todo" }) do eq(Chat.parse(other), nil, other) end

local NOTHING = "There is nothing left to do on the to-do list."
eq(answer("", 1), NOTHING, "empty"); eq(answer("\n  \n", 1), NOTHING, "blank")
eq(answer("wood\n\nstone\n", 4), "To-do list:|wood|stone", "one page")
eq(answer("[x] wood\n[ ] stone", 1), "To-do list:|stone", "ticked tasks are left out"); eq(answer("[x] wood", 1), NOTHING, "all ticked")
local long = {}
for i = 1, 21 do long[i] = "L" .. i end
long = table.concat(long, "\n")
eq(answer(long, 1), "To-do list, page 1 of 3 (!todo 2 for more):|L1|L2|L3|L4|L5|L6|L7|L8|L9|L10", "first page")
eq(answer(long, 3), "To-do list, page 3 of 3:|L21", "last page"); eq(answer(long, 9), answer(long, 3), "past the end")
print("chat: ok")
