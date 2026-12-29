-- A list of tasks, written as text: one task per line, and "[x] " in front of a ticked one.
-- As text it can be combined line by line (notes.lua) and kept in a file (store.lua).
-- No game calls here.

local Tasks = { MAX_BYTES = 120 }

-- The tasks of a text: { label, done } each.
function Tasks.parse(text)
    local list = {}
    for line in text:gmatch("[^\r\n]+") do
        local mark, label = line:match("^%s*%[([xX ])%]%s+(.-)%s*$")
        if not mark then mark, label = " ", line:match("^%s*(.-)%s*$") end
        if label ~= "" then list[#list + 1] = { label = label, done = mark ~= " " } end
    end
    return list
end

function Tasks.write(list)
    local lines = {}
    for i, task in ipairs(list) do lines[i] = (task.done and "[x] " or "[ ] ") .. task.label end
    return table.concat(lines, "\n")
end

-- The labels of the tasks that are still open.
function Tasks.open(text)
    local labels = {}
    for _, task in ipairs(Tasks.parse(text)) do
        if not task.done then labels[#labels + 1] = task.label end
    end
    return labels
end

-- The three changes return the new text.

-- typed: what the player wrote. Each line becomes a task.
function Tasks.add(text, typed)
    local list = Tasks.parse(text)
    for line in typed:gmatch("[^\r\n]+") do
        local label = line:gsub("%c", " "):match("^%s*(.-)%s*$")
        if label ~= "" then list[#list + 1] = { label = label, done = false } end
    end
    return Tasks.write(list)
end

-- Ticks or unticks the task shown at place `index`. Someone else can have changed the list since
-- it was shown, so without the same task there, the first one like it is taken.
function Tasks.toggle(text, index, shown)
    local list = Tasks.parse(text)
    local function same(task) return task and task.label == shown.label and task.done == shown.done end
    if not same(list[index]) then
        index = nil
        for i, task in ipairs(list) do if same(task) then index = i; break end end
        if not index then return text end
    end
    list[index].done = not list[index].done
    return Tasks.write(list)
end

function Tasks.clearDone(text)
    local left = {}
    for _, task in ipairs(Tasks.parse(text)) do
        if not task.done then left[#left + 1] = task end
    end
    return Tasks.write(left)
end

-- True when a typed task is longer than fits on the screen.
function Tasks.tooLong(typed)
    for line in typed:gmatch("[^\r\n]+") do
        if #line > Tasks.MAX_BYTES then return true end
    end
    return false
end

return Tasks
