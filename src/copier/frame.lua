---------------------------------------------------------------- frame
local modeMenu = false
TOOL_INFO = function()
  local n, len = 0, 0
  for i = 0, r.CountSelectedMediaItems(0) - 1 do
    local it = r.GetSelectedMediaItem(0, i)
    local tk = r.GetActiveTake(it)
    if tk and not r.TakeIsMIDI(tk) then n = n + 1; len = len + r.GetMediaItemInfo_Value(it, "D_LENGTH") end
  end
  if n == 0 then return "(no item selected)" end
  return ("%d item%s, %.1f sec"):format(n, n > 1 and "s" or "", len)
end

TOOL_FRAME = function()
  row("minnote", "MIN NOTE", "ms", 120, 2, 10)
  -- MODE: click = list, wheel = next/previous
  local x, w, y = 24, W - 48, 146
  local hov = interact("mode", x, y, w, 24)
  if hov and M.pressed then modeMenu = true end
  if hov and M.wheel ~= 0 then P.mode = (P.mode - 1 + (M.wheel > 0 and -1 or 1)) % #MODES + 1 end
  local lw = text("MODE:", x, y + 5, 12, INK, nil, 1, true)
  local m = MODES[P.mode] or MODES[1]
  local vw = text(m.key .. " v", x + w, y + 4, 14, hov and RED or NAVY, "r")
  col(LINE)
  for dx = x + lw + 8, x + w - vw - 8, 5 do gfx.rect(sc(dx), sc(y + 15), math.max(1, sc(1)), math.max(1, sc(1)), 1) end
  hline(x, y + 23, w, 1, LINE)
  text(m.info, x + w, y + 27, 9, DIM, "r")
  text("SENSITIVITY:", 24, 190, 12, INK, nil, 1, true)
  knob("sens", W / 2, 254, 40, {
    drag = 0.04, fine = 0.005, wheel = 0.1, wheelFine = 0.01,
    loL = "1", hiL = "10", fmt = fmtN,
  })
  stamp("COPY", 24, 326, W - 48, 42)
  footer(380)
end

TOOL_ACTION = function() copy() end

TOOL_POST = function()
  if not modeMenu then return end
  modeMenu = false
  local items = {}
  for i, m in ipairs(MODES) do items[i] = (i == P.mode and "!" or "") .. m.key .. "  -  " .. m.info end
  gfx.x, gfx.y = M.x, M.y
  local c = gfx.showmenu(table.concat(items, "|"))
  M.prev, active = false, nil
  if c and c > 0 then P.mode = c; save() end
end

