-- ############################
-- ## Generated with Matugen ##
-- ############################
-- ## Manual edit is not recommended,
-- ## Except for testing.

return {
  source = "{{ colors.source_color.light.hex }}",

  background = "{{ colors.background.light.hex }}",
  foreground = "{{ colors.on_surface.light.hex }}",
  cursor = "{{ colors.primary.light.hex }}",

  -- ANSI 0..15. Normal slots are the MD3 accents, bright slots lift the
  -- same jobs onto the `*_fixed`/container tones (like the other general
  -- templates) so a normal color is never identical to its bright pair.
  colors = {
    "{{ colors.surface_container_lowest.light.hex }}",
    "{{ colors.error.light.hex }}",
    "{{ colors.tertiary.light.hex }}",
    "{{ colors.secondary.light.hex }}",
    "{{ colors.primary.light.hex }}",
    "{{ colors.tertiary.light.hex | lighten: -10 }}",
    "{{ colors.secondary.light.hex | lighten: -10 }}",
    "{{ colors.on_surface.light.hex }}",

    "{{ colors.outline.light.hex }}",
    "{{ colors.error_container.light.hex | blend: {{ colors.primary.light.hex }}, 0.6 | lighten: 40 }}",
    "{{ colors.tertiary_container.light.hex }}",
    "{{ colors.secondary_container.light.hex }}",
    "{{ colors.primary_container.light.hex }}",
    "{{ colors.tertiary_fixed.light.hex }}",
    "{{ colors.secondary.light.hex | lighten: -8 }}",
    "{{ colors.on_surface.light.hex | lighten: 10 }}",
  },

  extra = {
    accent = {
      primary = "{{ colors.primary.light.hex }}",
      secondary = "{{ colors.secondary.light.hex }}",
      tertiary = "{{ colors.tertiary.light.hex }}",
      on_accent = "{{ colors.on_primary.light.hex }}",
      on_tertiary = "{{ colors.on_tertiary.light.hex }}",
    },

    container = {
      primary = "{{ colors.primary_container.light.hex }}",
      on_primary = "{{ colors.on_primary_container.light.hex }}",
      secondary = "{{ colors.secondary_container.light.hex }}",
      on_secondary = "{{ colors.on_secondary_container.light.hex }}",
      tertiary = "{{ colors.tertiary_container.light.hex }}",
      on_tertiary = "{{ colors.on_tertiary_container.light.hex }}",
    },

    text = {
      primary = "{{ colors.on_surface.light.hex }}",
      secondary = "{{ colors.on_surface_variant.light.hex }}",
      muted = "{{ colors.outline.light.hex }}",
      link = "{{ colors.primary.light.hex }}",
      visited = "{{ colors.secondary.light.hex }}",
    },

    layer = {
      base = "{{ colors.background.light.hex }}",
      mantle = "{{ colors.surface_container_lowest.light.hex }}",
      crust = "{{ colors.surface_container_low.light.hex }}",
      surface = "{{ colors.surface.light.hex }}",
      surface_raised = "{{ colors.surface_container_high.light.hex }}",
      surface_overlay = "{{ colors.surface_container_highest.light.hex }}",
    },

    border = {
      default = "{{ colors.outline_variant.light.hex }}",
      active = "{{ colors.primary.light.hex }}",
      medium = "{{ colors.outline.light.hex }}",
    },

    status = {
      success = "#86A361",
      warning = "#C6A664",
      error = "{{ colors.error.light.hex }}",
      critical = "#D16D6D",
      info = "{{ colors.primary.light.hex }}",
    },

    fg = {
      dim = "{{ colors.outline_variant.light.hex }}",
      dim_muted = "{{ colors.outline.light.hex }}",
      disabled = "{{ colors.outline.light.hex }}",
    },

    bg = {
      conflict = "{{ colors.error_container.light.hex }}",
      disk_usage = "{{ colors.secondary_container.light.hex }}",
    },

    -- Setiap peran tetap berasal dari warna matugen. Keluarga aksen
    -- (primary = violet, tertiary = rose) dibagi lagi lewat `lighten` negatif
    -- yang menaikkan saturasi, sehingga token yang berkerabat punya nada
    -- berbeda tanpa keluar dari aksen wallpaper. `blend` dipakai untuk
    -- menggeser hue token "whisper" agar menyatu dengan aksen (blend di sini
    -- menjaga terang/saturasi, jadi cuma menggeser hue).
    syntax = {
      -- Whisper: tetap redup, tapi dihangatkan ke hue aksen
      comment = "{{ colors.outline.light.hex | blend: {{ colors.tertiary.light.hex }}, 0.5 }}",
      punctuation = "{{ colors.outline.light.hex }}",
      property = "{{ colors.on_surface.light.hex | lighten: -1 }}",
      parameter = "{{ colors.on_surface.light.hex | lighten: -5 }}",

      -- Hero: struktur kalimat (tiga nada violet)
      keyword = "{{ colors.primary.light.hex }}",
      statement = "{{ colors.tertiary.light.hex }}",
      ["return"] = "{{ colors.primary.light.hex }}",
      import = "{{ colors.primary.light.hex | lighten: -10 }}",
      decorator = "{{ colors.primary.light.hex | lighten: -6 }}",

      -- Cast: yang dipanggil vs tipe
      ["function"] = "{{ colors.primary.light.hex | lighten: -10 }}",
      method = "{{ colors.primary.light.hex | lighten: -9 }}",
      type = "{{ colors.primary.light.hex | lighten: -5 }}",
      class = "{{ colors.primary.light.hex | lighten: -13 }}",
      builtin = "{{ colors.primary.light.hex | lighten: -15 }}",

      -- Data: rose untuk string, lavender untuk angka/konstanta
      string = "{{ colors.tertiary.light.hex | lighten: -14 }}",
      number = "{{ colors.secondary.light.hex | lighten: -14 }}",
      boolean = "{{ colors.tertiary.light.hex | lighten: -8 }}",
      constant = "{{ colors.secondary.light.hex | lighten: -20 }}",
      variable = "{{ colors.on_surface.light.hex }}",
      identifier = "{{ colors.on_surface.light.hex }}",

      -- Special
      operator = "{{ colors.secondary.light.hex | lighten: -4 }}",
      regex = "{{ colors.tertiary.light.hex | lighten: -26 }}",
      builtin_variable = "{{ colors.secondary.light.hex | lighten: -8 }}",
      special = "{{ colors.tertiary.light.hex | blend: {{ colors.secondary.light.hex }}, 0.5 | lighten: -10 }}",

      -- Diagnostics / destructive syntax
      exception = "{{ colors.error.light.hex }}",
      tag = "{{ colors.error.light.hex }}",
      attribute = "{{ colors.primary.light.hex | lighten: -17 }}",
    },

    ui = {
      bg_statusline = "{{ colors.surface_container.light.hex }}",
      gutter = "{{ colors.surface_container_high.light.hex }}",
    },
  },
}
