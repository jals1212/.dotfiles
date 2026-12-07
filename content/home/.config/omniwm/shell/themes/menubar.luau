-- SPDX-License-Identifier: GPL-2.0-only
-- Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM
--
-- Modified from OmniWM's catppuccin theme: its dark palette for both appearances (one shared table),
-- with white text and a transparent border, so the transparent workspace bar
-- reads like the macOS menu bar on any wallpaper.

local palette = {
    background = "#11111B",
    surface = "#181825",
    elevatedSurface = "#1E1E2E",
    foreground = "#FFFFFF",
    secondaryForeground = "#EBEBF0",
    mutedForeground = "#C7C7CC",
    border = "#00000000",
    accent = "#CBA6F7",
    accentForeground = "#11111B",
    success = "#A6E3A1",
    warning = "#F9E2AF",
    error = "#F38BA8",
    focus = "#CBA6F7",
    shadow = "#11111B",
    scrim = "#11111B66",
    badge = "#D36F8C",
    red = "#F38BA8",
    orange = "#FAB387",
    yellow = "#F9E2AF",
    green = "#A6E3A1",
    mint = "#9DE3BC",
    teal = "#94E2D5",
    cyan = "#74C7EC",
    blue = "#89B4FA",
    indigo = "#B4BEFE",
    purple = "#CBA6F7",
    pink = "#F5C2E7",
    brown = "#AC8A75",
    gray = "#666A7F",
}

return {
    light = palette,
    dark = palette,
}
