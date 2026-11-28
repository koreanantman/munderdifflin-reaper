-- @description Binder
-- @author Byungkyu Lee
-- @version 2.5
-- @changelog Binder folder can be moved (FOLDER in the header)
-- @about Your filing system for track templates, FX chains and audio snippets.
--   Shows everything in REAPER's TrackTemplates / FXChains folders as LOOSE PAPERS,
--   lets you file them into your own binders and tabs (references only, nothing moves),
--   and drag them straight onto tracks. Selected items are filed as audio copies.
--   The filing (index) is saved in <resource>/Binder and can be exported / imported.

local r = reaper
local SEC, TOOL = "BK_Binder", "Binder"
local W, H = 440, 650
local P = { sort = 1, showhidden = false, loosepage = 1 }
local LIM, Q, QF, NAMES = {}, {}, {}, {}
local HELP = {
  "ATTACHMENT 1 OF 1",
  "Re: How to use the Binder",
  "",
  "BINDER > TAB > SECTION > paper.",
  "ALL shows REAPER's own folders as-is.",
  "Your binders only hold references.",
  "",
  "DRAG paper -> binder / tab / section .. file",
  "DRAG paper -> paper ........... reorder",
  "DRAG paper -> REAPER track .... use it",
  "DOUBLE-CLICK ........ use on selection",
  "SHIFT / CTRL-CLICK ... select many",
  "RIGHT-CLICK .......... do things to them",
  "FILE IT .. items -> audio, tracks -> TT/FX",
  "DROP files from anywhere .... saved here",
  "CTRL+Z undo   CTRL+F search   CTRL+A all",
  "FOLDER ......... where Binder keeps its files",
  "DEL .................. shred selection",
  "SPACE / click wave .... listen (audio)",
  "",
  "Shredded files wait in Binder/_Shredded.",
  "Undo works. Like a real office. It does not.",
}
local FONT_UP = 1     -- +1 pt on every text size
local UI_SCALE = tonumber(reaper.GetExtState("BK_Office", "ui_scale")) or 1.265  -- set on the Munder Difflin card
local TOOL_FRAME, TOOL_INFO, TOOL_ACTION, TOOL_POST, TOOL_KEY, TOOL_THEME
