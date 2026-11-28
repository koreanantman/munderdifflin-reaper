# Design guide

## Direction
A 2000s paper-company office: interoffice memos, forms, rubber stamps, sticky notes,
binders on a shelf, a beige rotary phone, a business card. Light and minimal, but every
element should look like an object someone in that office would actually have.
The Office is set 2005-2013; do not drift into 1970s styling (that was tried, see decisions).

## What Byungkyu dislikes (hard rules)
- Anything that reads as AI-generated: rounded cards, gradients/gloss, generic dark mode
  dashboards, flat vector characters, the "beige + charcoal + one red accent" default,
  tracked-out uppercase headers on everything, a joke on every control.
- Long or invented UI words. Use short, common words ("Clean", "Move", "Hide"), not
  "Unified Lettering Mode". Explanations go in the sticky-note attachment, not in the UI.
- Small text. Every round of feedback asked for bigger. When unsure, go bigger.

## Memo theme (shared tools, Shredder)
| Name | RGB (0-1) | Use |
|---|---|---|
| PAPER | 0.965 0.953 0.918 | background |
| INK | 0.13 0.13 0.15 | text, rules, knob body |
| NAVY | 0.13 0.22 0.46 | filled-in values (ballpoint) |
| RED | 0.76 0.14 0.12 | stamp, hover/active value |
| DIM | 0.50 0.49 0.46 | labels |
| LINE | 0.78 0.77 0.72 | hairlines, dotted leaders |
| NOTE | 0.99 0.93 0.58 | sticky note (text on it always dark) |

- Type: "Typewriter" = Courier New (Win/mac) / Liberation Mono; "Clean" = Consolas / Menlo /
  DejaVu Sans Mono. Every size gets `FONT_UP` (+1). Sans (Arial/Helvetica) only on Reception's
  dial and the card.
- Window: 2 px INK border + inner hairline (added because borderless windows looked unfinished).
- Header: INTEROFFICE MEMO + date, double rule, FROM: random staff name (changes after each
  action), RE: live info, SUBJ: tool name, ATTACHMENT (1) > opens the sticky note (also `?`/F1).
- Fields: `LABEL: ........ value unit`, value in NAVY, RED while dragging.
- Knob: dark disc, light dot, 10 ticks, NAVY arc; value below.
- Checkbox: `[x] LABEL`. Main action: red double-outline rubber stamp, fills red while pressed.
- Footer: `cc: <status>` then a hairline and "Regional Manager: Michael Scott".

## Binder extras
Spines with paper label pockets and finger holes, a shelf board, index tabs, a lined sheet
with red margin and punched holes, section bars tinted from the page colour.

## Reception and the card
- Reception: beige face, chrome ring, dark finger wheel, 10 holes (custom dials light blue,
  operator pink), metal finger stop, centre paper card. No letter-spaced title on the dial.
- Card: off-white stock on a grey desk, sans type, a short red rule, flip animation.

## Copy
- UI English. Humour lives in the help notes, the card and the FROM names, not in buttons.
- Character names are fine as text; no logos, show quotes or likenesses.
