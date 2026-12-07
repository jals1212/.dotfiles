-- Layout indicator: the layout (niri or dwindle) of this bar's focused workspace.
-- init.luau publishes it as shell keys "layout.<workspace id>"; Bar.layout (which needs
-- statusBar.showLayout) is only the fallback until the first value arrives.
-- Clicking it toggles the layout, like Ctrl+Opt+/.

spanIslands = true

local look = require("../lib/look")

local SYMBOLS = {
    niri = { name = "rectangle.split.3x1", help = "Niri (Scrolling): click to switch to Dwindle" },
    dwindle = { name = "rectangle.split.2x2", help = "Dwindle (BSP): click to switch to Niri" },
}

function render(ctx: Context)
    local bar = ctx.data.bar
    local layout = bar.layout
    for _, workspace in ipairs(bar.workspaces) do
        if workspace.focused then
            layout = ctx.data.vars["layout." .. workspace.id] or layout
        end
    end
    local symbol = SYMBOLS[layout]
    if symbol == nil then
        return ui.row{}
    end
    -- Click: the "toggle-layout" command that init.luau exports to widgets.
    return ui.stack{ onClick = function() omniwm.invokeFlexCommand("toggle-layout") end,
        help = omniwm.l10n(symbol.help),
        look.glyph{ name = symbol.name, size = look.px(ctx, "icon"), weight = "medium",
            color = "secondaryForeground" } }
end
