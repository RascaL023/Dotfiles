return {
  "sphamba/smear-cursor.nvim",
  event = "VeryLazy",
  opts = function()
    local colors = require("appearance").colors

    return {
      cursor_color = colors.magenta,
      transparent_bg_fallback_color = colors.bg_highlight,
      particles_enabled = true,
      stiffness = 0.5,
      trailing_stiffness = 0.2,
      trailing_exponent = 5,
      damping = 0.6,
      gradient_exponent = 0,
      gamma = 1,
      never_draw_over_target = true,
      hide_target_hack = true,
      particle_spread = 1,
      particles_per_second = 500,
      particles_per_length = 50,
      particle_max_lifetime = 800,
      particle_max_initial_velocity = 20,
      particle_velocity_from_cursor = 0.5,
      particle_damping = 0.15,
      particle_gravity = -50,
      min_distance_emit_particles = 0,
      legacy_computing_symbols_support = true,
    }
  end,
}
