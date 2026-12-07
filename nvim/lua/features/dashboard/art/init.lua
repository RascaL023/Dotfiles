local art = {
  stone = require("features.dashboard.art.stone"),
  tree = require("features.dashboard.art.tree"),
  anime = require("features.dashboard.art.anime"),
}

local function to_lines(value)
  if type(value) == "table" then
    return value
  end

  return vim.split(value, "\n")
end

return {
  names = { "stone", "tree", "anime" },
  get = function(name)
    return to_lines(art[name] or art.stone)
  end,
}
