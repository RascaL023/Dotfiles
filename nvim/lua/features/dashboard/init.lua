local layout = require("features.dashboard.layout")

local M = {}

function M.opts(art_name)
  return layout.build(art_name)
end

return M
