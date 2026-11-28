---------------------------------------------------------------- run
local function fitScale(w, h)
  if not r.my_getViewport then return end
  local mx, my = r.GetMousePosition()
  local l, t, rr, b = r.my_getViewport(0, 0, 0, 0, mx, my, mx, my, true)
  local sw, sh = (rr or 0) - (l or 0), math.abs((b or 0) - (t or 0))
  if sw > 200 and sh > 200 then
    UI_SCALE = math.min(UI_SCALE, (sh * 0.92) / h, (sw * 0.95) / w)
  end
end
math.randomseed(math.floor(os.time() + (r.time_precise() % 1) * 1e6))
load()
fitScale(W, H)
do
  local dock = tonumber(r.GetExtState(SEC, "dock")) or 0
  local wx = tonumber(r.GetExtState(SEC, "wx"))
  local wy = tonumber(r.GetExtState(SEC, "wy"))
  gfx.ext_retina = 1
  local k = UI_SCALE or 1
  gfx.init(TOOL, math.floor(W * k + 0.5), math.floor(H * k + 0.5), dock, wx, wy)
end
r.atexit(function()
  local d, x, y = gfx.dock(-1, 0, 0, 0, 0)
  r.SetExtState(SEC, "dock", tostring(d), true)
  if x then r.SetExtState(SEC, "wx", tostring(x), true); r.SetExtState(SEC, "wy", tostring(y), true) end
  save()
end)
applyTheme(true)
loop()
