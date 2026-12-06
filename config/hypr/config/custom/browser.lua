hl.on("hyprland.start", function()
    hl.exec_cmd("helium-browser")
end)

hl.window_rule({
    match = { class = "helium-browser" },
    workspace = "2 silent",
})