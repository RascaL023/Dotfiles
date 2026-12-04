-- ############################
-- ## Generated with Matugen ##
-- ############################
-- ## Manual edit is not recommended,
-- ## Except for testing.

return {
  source = "{{ colors.source_color.dark.hex }}",

  background = "{{ colors.background.dark.hex }}",
  foreground = "{{ colors.on_surface.dark.hex }}",
  cursor = "{{ colors.primary.dark.hex }}",

  -- ANSI 0..15. Normal slots are the MD3 accents, bright slots lift the
  -- same jobs onto the `*_fixed`/container tones (like the other general
  -- templates) so a normal color is never identical to its bright pair.
  colors = {
    "{{ colors.surface_container_lowest.dark.hex }}",
    "{{ colors.error.dark.hex }}",
    "{{ colors.tertiary.dark.hex }}",
    "{{ colors.secondary.dark.hex }}",
    "{{ colors.primary.dark.hex }}",
    "{{ colors.tertiary.dark.hex | lighten: -10 }}",
    "{{ colors.secondary.dark.hex | lighten: -10 }}",
    "{{ colors.on_surface.dark.hex }}",

    "{{ colors.outline.dark.hex }}",
    "{{ colors.error_container.dark.hex | blend: {{ colors.primary.dark.hex }}, 0.6 | lighten: 40 }}",
    "{{ colors.tertiary_container.dark.hex }}",
    "{{ colors.secondary_container.dark.hex }}",
    "{{ colors.primary_container.dark.hex }}",
    "{{ colors.tertiary_fixed.dark.hex }}",
    "{{ colors.secondary.dark.hex | lighten: -8 }}",
    "{{ colors.on_surface.dark.hex | lighten: 10 }}",
  },

  extra = {
    accent = {
      primary = "{{ colors.primary.dark.hex }}",
      secondary = "{{ colors.secondary.dark.hex }}",
      tertiary = "{{ colors.tertiary.dark.hex }}",
      on_accent = "{{ colors.on_primary.dark.hex }}",
      on_tertiary = "{{ colors.on_tertiary.dark.hex }}",
    },

    container = {
      primary = "{{ colors.primary_container.dark.hex }}",
      on_primary = "{{ colors.on_primary_container.dark.hex }}",
      secondary = "{{ colors.secondary_container.dark.hex }}",
      on_secondary = "{{ colors.on_secondary_container.dark.hex }}",
      tertiary = "{{ colors.tertiary_container.dark.hex }}",
      on_tertiary = "{{ colors.on_tertiary_container.dark.hex }}",
    },

    text = {
      primary = "{{ colors.on_surface.dark.hex }}",
      secondary = "{{ colors.on_surface_variant.dark.hex }}",
      muted = "{{ colors.outline.dark.hex }}",
      link = "{{ colors.primary.dark.hex }}",
      visited = "{{ colors.secondary.dark.hex }}",
    },

    layer = {
      base = "{{ colors.background.dark.hex }}",
      mantle = "{{ colors.surface_container_lowest.dark.hex }}",
      crust = "{{ colors.surface_container_low.dark.hex }}",
      surface = "{{ colors.surface.dark.hex }}",
      surface_raised = "{{ colors.surface_container_high.dark.hex }}",
      surface_overlay = "{{ colors.surface_container_highest.dark.hex }}",
    },

    border = {
      default = "{{ colors.outline_variant.dark.hex }}",
      active = "{{ colors.primary.dark.hex }}",
      medium = "{{ colors.outline.dark.hex }}",
    },

    status = {
      success = "#86A361",
      warning = "#C6A664",
      error = "{{ colors.error.dark.hex }}",
      critical = "#D16D6D",
      info = "{{ colors.primary.dark.hex }}",
    },

    fg = {
      dim = "{{ colors.outline_variant.dark.hex }}",
      dim_muted = "{{ colors.outline.dark.hex }}",
      disabled = "{{ colors.outline.dark.hex }}",
    },

    bg = {
      conflict = "{{ colors.error_container.dark.hex }}",
      disk_usage = "{{ colors.secondary_container.dark.hex }}",
    },

    -- Setiap peran tetap berasal dari warna matugen. Keluarga aksen
    -- (primary = violet, tertiary = rose) dibagi lagi lewat `lighten` negatif
    -- yang menaikkan saturasi, sehingga token yang berkerabat punya nada
    -- berbeda tanpa keluar dari aksen wallpaper. `blend` dipakai untuk
    -- menggeser hue token "whisper" agar menyatu dengan aksen (blend di sini
    -- menjaga terang/saturasi, jadi cuma menggeser hue).
    syntax = {
      -- Whisper: tetap redup, tapi dihangatkan ke hue aksen
      comment = "{{ colors.outline.dark.hex | blend: {{ colors.tertiary.dark.hex }}, 0.5 }}",
      punctuation = "{{ colors.outline.dark.hex }}",
      property = "{{ colors.on_surface.dark.hex | lighten: -1 }}",
      parameter = "{{ colors.on_surface.dark.hex | lighten: -5 }}",

      -- Hero: struktur kalimat (tiga nada violet)
      keyword = "{{ colors.primary.dark.hex }}",
      statement = "{{ colors.tertiary.dark.hex }}",
      ["return"] = "{{ colors.primary.dark.hex }}",
      import = "{{ colors.primary.dark.hex | lighten: -10 }}",
      decorator = "{{ colors.primary.dark.hex | lighten: -6 }}",

      -- Cast: yang dipanggil vs tipe
      ["function"] = "{{ colors.primary.dark.hex | lighten: -10 }}",
      method = "{{ colors.primary.dark.hex | lighten: -9 }}",
      type = "{{ colors.primary.dark.hex | lighten: -5 }}",
      class = "{{ colors.primary.dark.hex | lighten: -13 }}",
      builtin = "{{ colors.primary.dark.hex | lighten: -15 }}",

      -- Data: rose untuk string, lavender untuk angka/konstanta
      string = "{{ colors.tertiary.dark.hex | lighten: -14 }}",
      number = "{{ colors.secondary.dark.hex | lighten: -14 }}",
      boolean = "{{ colors.tertiary.dark.hex | lighten: -8 }}",
      constant = "{{ colors.secondary.dark.hex | lighten: -20 }}",
      variable = "{{ colors.on_surface.dark.hex }}",
      identifier = "{{ colors.on_surface.dark.hex }}",

      -- Special
      operator = "{{ colors.secondary.dark.hex | lighten: -4 }}",
      regex = "{{ colors.tertiary.dark.hex | lighten: -26 }}",
      builtin_variable = "{{ colors.secondary.dark.hex | lighten: -8 }}",
      special = "{{ colors.tertiary.dark.hex | blend: {{ colors.secondary.dark.hex }}, 0.5 | lighten: -10 }}",

      -- Diagnostics / destructive syntax
      exception = "{{ colors.error.dark.hex }}",
      tag = "{{ colors.error.dark.hex }}",
      attribute = "{{ colors.primary.dark.hex | lighten: -17 }}",
    },

    ui = {
      bg_statusline = "{{ colors.surface_container.dark.hex }}",
      gutter = "{{ colors.surface_container_high.dark.hex }}",
    },
  },
}
