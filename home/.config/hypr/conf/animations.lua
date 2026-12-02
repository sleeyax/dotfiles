-- -----------------------------------------------------
-- Animations
-- Everything off except the special workspace, whose slide is what sets it apart from a workspace switch.
-- -----------------------------------------------------

hl.config({
    animations = {
        enabled = true,
    },
})

hl.animation({ leaf = "global", enabled = false })

hl.curve("md3_decel", { type = "bezier", points = { {0.05, 0.7}, {0.1, 1} } })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 3, bezier = "md3_decel", style = "slidevert" })
