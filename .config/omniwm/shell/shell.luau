return {
    profiles = {
        default = {
            drawer = {
                right = {
                    edge = "right",
                    widgets = {
                        "input-source",
                    },
                },
            },
            theme = "wallpaper",
            scheme = "tonalSpot",
        },
        mullion = {
            theme = "wallpaper",
            center = {
                "mic",
                "live",
                "helper",
                "system-stats",
            },
            leading = {
                "omniwm",
                "workspaces",
                "scratchpads",
            },
            trailing = {
                "tray",
                "notifications",
                "controls",
                "control-center",
                "clock",
                "power",
            },
            priority = {
                "omniwm",
                "workspaces",
                "controls",
                "clock",
                "mic",
                "live",
                "control-center",
                "scratchpads",
                "helper",
                "notifications",
                "tray",
                "power",
                "system-stats",
                "hidden-bar",
                "weather",
                "columns",
            },
        },
    },
    profile = "mullion",
}
