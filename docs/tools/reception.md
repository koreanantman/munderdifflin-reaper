# Reception

Launcher drawn as a rotary phone dial. Source: `src/reception.lua` (standalone; also the
**ReaPack package file**: its header carries `@version`, `@changelog`, `@provides`).

- Holes: 1 SHRED, 2 STAPLE, 3 COPY, 4 BIND (open `munderdifflin_<Tool>.lua` from the same
  folder via `AddRemoveReaScript` + `Main_OnCommand`, then close).
- 5-9: custom dials. Empty hole click or right-click = assign (command ID; with SWS the
  clipboard is pre-filled if it holds an ID). Label auto from the action name, 6 letters.
- 0: OPER (pink hole) opens the Munder Difflin card.
- Keys 0-9 dial. Esc closes. Leaving the window with the mouse closes it (0.45 s grace).
- Dial animation: wind to the finger stop (112°) with ease-in-out, tiny bump, return at
  near-constant speed easing into rest; launch fires at the stop.
- Lettering: dial digits/words and centre card in bold sans (Arial / Helvetica) because
  Courier New at small sizes looked broken on Windows; header/footer stay typewriter.
- Opens centred on the mouse; borderless if js_ReaScriptAPI is installed.
- Draws at real window pixels (`S = min(gfx.w/W, gfx.h/H)`), see architecture.md.
