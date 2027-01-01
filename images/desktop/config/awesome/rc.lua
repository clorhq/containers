local gears = require("gears")
local awful = require("awful")
local wibox = require("wibox")
local beautiful = require("beautiful")
require("awful.autofocus")

local assets = "/usr/share/clor/desktop/"
local accent, panel = "#8efaa9", "#121317"
local join = gears.table.join
beautiful.init(gears.filesystem.get_themes_dir() .. "default/theme.lua")
beautiful.bg_normal, beautiful.bg_focus = panel, accent
beautiful.fg_normal, beautiful.fg_focus = "#f3f4f7", panel
beautiful.border_normal, beautiful.border_focus = "#30333a", accent
beautiful.titlebar_bg_focus, beautiful.titlebar_fg_focus = "#252a2a", accent
beautiful.taglist_fg_empty = "#a4a6af"
beautiful.taglist_squares_sel, beautiful.taglist_squares_unsel = nil, nil
beautiful.tasklist_plain_task_name = true

awesome.register_xproperty("CLOR_SCALE", "number")
local density = 1
local function px(size)
    return math.floor(size * density + 0.5)
end

local function search()
    awful.spawn({"rofi", "-show", "drun", "-dpi", tostring(px(96)), "-font", "Inter Medium 12"})
end

local function clickable(widget, action)
    widget:buttons(join(awful.button({}, 1, action)))
    return widget
end

local function rounded(cr, width, height)
    gears.shape.rounded_rect(cr, width, height, px(12))
end

local function icon(name, size)
    local image = wibox.widget.imagebox(assets .. name)
    image.forced_width, image.forced_height = px(size), px(size)
    return wibox.container.place(image)
end

local apps = {
    {"Chromium", "chromium.svg", "chromium --no-first-run --no-default-browser-check --disable-infobars"},
    {"Firefox", "firefox.svg", "firefox"},
    {"Ghostty", "utilities-terminal.svg", "desktop-app ghostty"},
    {"Files", "system-file-manager.svg", "pcmanfm"},
}

local function dock()
    local row = wibox.layout.fixed.horizontal()
    for _, app in ipairs(apps) do
        local tile = wibox.container.background(icon(app[2], 48), "#00000000", rounded)
        tile.forced_width, tile.forced_height = px(62), px(62)
        tile:connect_signal("mouse::enter", function() tile.bg = "#30343b" end)
        tile:connect_signal("mouse::leave", function() tile.bg = "#00000000" end)
        awful.tooltip({objects = {tile}, text = app[1], delay_show = 0.35})
        row:add(clickable(tile, function() awful.spawn(app[3]) end))
    end
    return wibox.container.place(row)
end

local function activate(c)
    c:emit_signal("request::activate", "click", {raise = true})
end

local function panel_widgets(s)
    local left = wibox.layout.fixed.horizontal()
    left.spacing = px(10)
    left:add(clickable(wibox.container.margin(icon("logo.png", 23), px(12), 0, 0, 0), search))
    local brand = wibox.widget.textbox("Clor")
    brand.font = "Inter Bold " .. px(15) .. "px"
    left:add(clickable(brand, search))
    local tags = awful.widget.taglist {
        screen = s, filter = awful.widget.taglist.filter.all,
        buttons = join(awful.button({}, 1, function(t) t:view_only() end)),
        layout = {spacing = px(5), layout = wibox.layout.fixed.horizontal},
        widget_template = {
            {
                {id = "text_role", align = "center", widget = wibox.widget.textbox},
                left = px(10), right = px(10), widget = wibox.container.margin,
            },
            id = "background_role", widget = wibox.container.background,
        },
    }
    left:add(wibox.container.margin(tags, px(12), px(14), px(7), px(7)))

    local tasks = awful.widget.tasklist {
        screen = s, filter = awful.widget.tasklist.filter.currenttags,
        buttons = join(awful.button({}, 1, function(c)
            if c == client.focus then c.minimized = true else activate(c) end
        end)),
    }
    local right = wibox.layout.fixed.horizontal()
    right.spacing = px(16)
    local find = wibox.widget.textbox("<span foreground='" .. accent .. "'>Apps</span>")
    find.font = beautiful.font
    right:add(clickable(wibox.container.margin(find, px(12), 0, 0, 0), search))
    local clock = wibox.widget.textclock("<span foreground='#babac2'>%a, %b %d</span>   <b>%H:%M</b>   ")
    clock.font = beautiful.font
    right:add(clock)
    s.bar:setup {left, wibox.container.margin(tasks, 0, 0, px(6), px(6)), right,
                 layout = wibox.layout.align.horizontal}
end

local function titlebar(c)
    local title = awful.titlebar.widget.titlewidget(c)
    title.align, title.font = "center", beautiful.font
    title:buttons(join(
        awful.button({}, 1, function() activate(c) awful.mouse.client.move(c) end),
        awful.button({}, 3, function() activate(c) awful.mouse.client.resize(c) end)
    ))
    local controls = wibox.layout.fixed.horizontal()
    local function control(symbol, action)
        local text = wibox.widget.textbox(symbol)
        text.align, text.font = "center", "Inter Medium " .. px(16) .. "px"
        text.forced_width = px(36)
        local button = wibox.container.background(text)
        button:connect_signal("mouse::enter", function() button.bg = "#41474d" end)
        button:connect_signal("mouse::leave", function() button.bg = nil end)
        button:buttons(join(awful.button({}, 1, nil, action)))
        controls:add(button)
    end
    control("−", function() c.minimized = true end)
    control("□", function() c.maximized = not c.maximized activate(c) end)
    control("×", function() c:kill() end)
    local logo = wibox.container.margin(awful.titlebar.widget.iconwidget(c), px(9), px(9), px(6), px(6))
    awful.titlebar(c, {size = px(32)}):setup {logo, title, controls, layout = wibox.layout.align.horizontal}
end

local function position_dock(s)
    local g = s.geometry
    s.dock:geometry {
        x = g.x + math.floor((g.width - px(268)) / 2), y = g.y + g.height - px(102),
        width = px(268), height = px(78),
    }
    s.dock.shape = rounded
end

-- Preserve the top edge and window controls when a tab gets smaller.
local function fit(c)
    if c.maximized or c.fullscreen or c.type ~= "normal" then return end
    local area = c.screen.workarea
    c.width = math.min(c.width, area.width - 2 * c.border_width)
    c.height = math.min(c.height, area.height - 2 * c.border_width)
    awful.placement.no_offscreen(c, {honor_workarea = true})
end

local function resize(s)
    gears.wallpaper.maximized(assets .. "wallpaper.png", s)
    position_dock(s)
    for _, c in ipairs(s.clients) do
        fit(c)
    end
end

local function scale()
    density = math.max(1, math.min(2, (awesome.get_xproperty("CLOR_SCALE") or 100) / 100))
    beautiful.font = "Inter Medium " .. px(13) .. "px"
    beautiful.taglist_font = "JetBrains Mono Bold " .. px(13) .. "px"
    beautiful.border_width = px(1)
    for s in screen do
        if s.bar then s.bar:remove() end
        s.bar = awful.wibar {position = "top", height = px(40), screen = s, bg = panel}
        panel_widgets(s)
        s.dock.widget = dock()
        position_dock(s)
    end
    for _, c in ipairs(client.get()) do
        local _, height = c:titlebar_top()
        if height > 0 then titlebar(c) end
    end
end

awful.screen.connect_for_each_screen(function(s)
    awful.tag({"01", "02", "03", "04"}, s, awful.layout.suit.floating)
    s.dock = wibox {screen = s, type = "desktop", visible = true, bg = panel}
    resize(s)
end)
scale()
awesome.connect_signal("xproperty::CLOR_SCALE", scale)
screen.connect_signal("property::geometry", resize)

root.buttons(join(awful.button({}, 3, search)))
root.keys(join(
    awful.key({"Mod1"}, "Tab", function()
        awful.client.focus.byidx(1)
        if client.focus then client.focus:raise() end
    end),
    awful.key({"Mod1"}, "F2", search),
    awful.key({"Control", "Mod1"}, "t", function() awful.spawn("desktop-app ghostty") end)
))
awful.rules.rules = {
    {rule = {}, properties = {
        focus = awful.client.focus.filter, raise = true,
        placement = awful.placement.centered + awful.placement.no_offscreen,
        keys = join(awful.key({"Mod1"}, "F4", function(c) c:kill() end)),
        buttons = join(
            awful.button({}, 1, activate),
            awful.button({"Mod1"}, 1, function(c) activate(c) awful.mouse.client.move(c) end),
            awful.button({"Mod1"}, 3, function(c) activate(c) awful.mouse.client.resize(c) end)
        ),
    }},
    {rule_any = {type = {"normal", "dialog"}}, properties = {titlebars_enabled = true}},
}
client.connect_signal("request::titlebars", titlebar)
client.connect_signal("manage", fit)
client.connect_signal("focus", function(c) c.border_color = accent end)
client.connect_signal("unfocus", function(c) c.border_color = beautiful.border_normal end)
