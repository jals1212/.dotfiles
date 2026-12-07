-- OmniWM workspace bar: the workspaces, the layout glyph (widgets/layout) and the
-- system stats, below the macOS menu bar, transparent, with the white-text menubar
-- theme (themes/).

return {
    profiles = {
        default = {
            leading = { "workspaces" },
            center = {},
            trailing = { "layout", "system-stats" },
            theme = "menubar",
            workspaceBar = {
                position = "belowMenuBar",
                reserveLayoutSpace = true,
                transparentBackground = true,
            },
        },
    },
}
