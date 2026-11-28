---------------------------------------------------------------- frame
TOOL_INFO = function()
  local n = r.CountSelectedMediaItems(0)
  if n == 0 then return "(no item selected)" end
  return ("%d layer%s"):format(n, n > 1 and "s" or "")
end

TOOL_FRAME = function()
  text("OFFSET:", 24, 124, 12, INK, nil, 1, true)
  knob("offset", W / 2, 216, 50, {
    drag = 0.4, fine = 0.02, wheel = 1, wheelFine = 0.1,
    loL = "0", hiL = "100", fmt = function(v) return fmtN(v) .. " ms" end,
  })
  stamp("STAMP!", 24, 318, W - 48, 42)
  footer(372)
end

TOOL_ACTION = function() staple() end

