--!strict
-- OmniWM config script (loaded after settings.luau). settings.luau holds one binding
-- per action (Ctrl+Opt+arrows for focus and move); the keymap API adds extra chords.
-- Ctrl+Opt+H/J/K/L focus left/down/up/right, Ctrl+Opt+Shift+H/J/K/L move the window.
-- Every OmniWM key stays on Ctrl+Opt.

omniwm.keymap.set("Control+Option+H", omniwm.cmd.focus("left"))
omniwm.keymap.set("Control+Option+J", omniwm.cmd.focus("down"))
omniwm.keymap.set("Control+Option+K", omniwm.cmd.focus("up"))
omniwm.keymap.set("Control+Option+L", omniwm.cmd.focus("right"))

omniwm.keymap.set("Control+Option+Shift+H", omniwm.cmd.move("left"))
omniwm.keymap.set("Control+Option+Shift+J", omniwm.cmd.move("down"))
omniwm.keymap.set("Control+Option+Shift+K", omniwm.cmd.move("up"))
omniwm.keymap.set("Control+Option+Shift+L", omniwm.cmd.move("right"))

-- Layout indicator: publish the layout of every visible or focused workspace as the
-- shell key "layout.<workspace name>"; the layout widget (shell/widgets/layout) reads it.
-- Key: the workspace name; the bar workspace id (BarWorkspace.id) is the workspace name.
local function publish(event: any)
    for _, row in ipairs(event.workspaces or {}) do
        if row.layout ~= nil and (row.visible or row.focused) then
            omniwm.dispatch("shell", "set", "layout." .. row.name, row.layout)
        end
    end
end

omniwm.on("layout.changed", publish, { reads = { "workspaces", "details" } })
omniwm.on("workspace.active", publish, { reads = { "workspaces", "details" } })

-- Clicking the layout widget toggles the layout of the active workspace (Ctrl+Opt+/).
omniwm.command("toggle-layout", function()
    omniwm.dispatch(omniwm.cmd.toggleWorkspaceLayout())
end, { fromWidgets = true })
