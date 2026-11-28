-- @description Stapler
-- @author Byungkyu Lee
-- @version 1.5
-- @changelog Size and lettering follow the Munder Difflin card
-- @about Lines up the first hit of every selected item (layers) and staggers them by an offset.
--   Drag a value up/down (Shift = fine), wheel nudges, double-click to type. Enter = stamp.

local r = reaper
local SEC, TOOL = "BK_Stapler", "Stapler"
local W, H = 300, 420
local P   = { offset = 0 }
local LIM = { offset = {0, 100} }
local Q   = { offset = 0 }      -- drag/wheel resolution (decimals)
local QF  = { offset = 2 }      -- shift-drag / typed resolution
local NAMES = { offset = "Offset (ms)" }
local HELP = {
  "ATTACHMENT 1 OF 1",
  "Re: How to use the Stapler",
  "",
  "Select 2+ items. Your layers.",
  "Press STAMP!. Every layer's",
  "first hit lines up with the",
  "top layer. OFFSET then pushes",
  "each next layer a bit later.",
  "0 ms = one solid stack.",
  "",
  "DRAG knob ......... up/down",
  "SHIFT+DRAG ........ fine",
  "WHEEL ............. nudge",
  "DOUBLE-CLICK ...... type it",
  "ENTER ............. stamp",
  "ESC ............... go home",
  "",
  "The top layer never moves.",
  "It has seniority.",
}
local FONT_UP = 1     -- +1 pt on every text size
local UI_SCALE = tonumber(reaper.GetExtState("BK_Office", "ui_scale")) or 1.265  -- set on the Munder Difflin card
local TOOL_FRAME, TOOL_INFO, TOOL_ACTION
