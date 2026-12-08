# Skins

How Absorb Tracker wears a `LibKa0s-Skin-1.0` skin. Spilled from
[ARCHITECTURE.md → Skins](./ARCHITECTURE.md#skins), which keeps a summary and points here.

Absorb Tracker wears a skin from `LibKa0s-Skin-1.0` (skinning-§1, chosen per profile under §2; the rollout is Ka0sAddonsCommonTasks
`docs/2026-10-29-SKINNING_ROLLOUT/`, after LootHistory's lead). It draws no window of its own, so the
skin reaches the HUD bars, their drag strips and the library's own surfaces.

- **The seam.** `core/SkinSetup.lua` registers the owner `"AbsorbTracker"` (the folder name) at file
  load with its read and write seams, `NS.SkinChoice` and `NS.WriteSkinChoice`, both through the
  settings seam (`NS.GetSetting`, `NS.SetByPath`), and publishes `NS.Skin`, the owner's facade. The
  choice is the profile's `skin` block: `source` and `skin`, the Scope's `ignorePanel` (on for a new
  profile, so the settings pages keep the client's look) and `ignoreFonts`, the Font and texture
  overrides `font` and `texture` (an LSM key each, `""` for the skin's own), the Font `outline`
  (`all`, `hud`, `off`) and `pickerSeen`. All eight are skip-render rows on General, drawn by the library's **Skin** tab (key `Appearance`), the
  strip's last tab (skinning-§3; [schema.md](schema.md), [settings-panel.md](settings-panel.md)).
- **Repaint flow.** `NS.ApplySkinChoice` runs right after `NS:InitDB` and on every profile switch,
  copy and reset (`adoptProfile`, `core/AbsorbTracker.lua`), applying the stored pair with the stored
  exceptions and overrides; each Skin row's `onChange` applies only its own half, so a tab pick is one
  effective change. `Skin:SetChoice` repaints every frame recorded for this owner and then fires
  `OnLooksChanged`, whose one listener republishes `APPEARANCE`: the bars are not recorded frames, so
  they repaint through the appearance pass every other restyle takes.
- **The HUD bars** (skinning-§6). Only texture, border and font follow the skin. Each unit carries
  three *Use the skin's ...* companions, the composers' `fromSkin` rows, default on (rollout X3):
  `barTextureFromSkin` governs the fill and the background texture (`bar.texture`; the skin has no
  background-texture token), `borderFromSkin` the border style and its thickness (`bar.borderStyle`,
  `bar.borderSize`, so a skin's thin edge is never drawn at the stored 12 px) and `fontFromSkin` the
  face only (`hud.font`). While a companion is on, the picker it governs is disabled and shows the
  skin's value; the stored pick is kept for when the player turns it off. The border is the
  exception (LibKa0s v1.85.0): a skin's `None` is no border of its own, so the stored style and
  thickness draw under it and the rows stay live, and a real style in a skin wins. `border` ships
  `None` for that reason, and a following bar with no edge reads the skin's size, not the stored 12. `NS.MediaKey`
  (`core/Data.lua`) resolves through `NS.Skin.Resolve`, which honors the Skin tab's Font and texture
  overrides, and never through `S.BarTexture`, which would replay the skin's texture over an unticked
  pick at the next switch. It runs in the appearance pass only, never on the absorb hot path. Since
  FS-AT-FLIP (LibKa0s v1.85.0, the owner's ruling of 2026-11-01, which reverses rollout X4 and D7)
  the fill, background, border and text colors and the Font shadow follow the skin too, each by a
  companion of its own (`barColorFromSkin`, `bgColorFromSkin`, `borderColorFromSkin`,
  `fontColorFromSkin`, `fontShadowFromSkin`), default on. The three owner tokens `at.barFill`,
  `at.barBg` and `at.barBorder` (`core/SkinSetup.lua`) keep this addon's pixels under Ka0s Default
  and follow `bar.fill`, `bar.bg` and `bar.border` elsewhere; the text reads `hud.text`
  (`S.HudTextColor`) and the shadow `S.HudShadow`. A class color comes first and has no companion.
  Since FB-AT-01 (LibKa0s v1.112.0, Core minor 20, options-ui-§17 v2.119.0) the order is the
  library's `FollowColor`: a class color that **resolves**, else the skin's color while the companion
  is on, else the swatch, so a target or focus bar whose class does not resolve (no unit, an NPC)
  follows the skin rather than the swatch. While the bars are unlocked or the sim is on, an absent
  target or focus resolves the player's class (the preview stand-in), and a target or focus swap
  repaints that bar's four colors (`NS.ApplyBarColors`, `modules/Display.lua`).
  The stored swatch waits for the companion to go off and is what a degraded facade draws. Since
  LibKa0s v1.82.0 the size and the flags meet the skin too: while
  `fontFromSkin` is on, the value text draws `S.HudFontSize(stored)` (`NS.GetFontSize`, ruling
  D-09), the stored size scaled by the skin's HUD size so the number is as wide in every skin (the
  stored value is never rewritten); and the Font flags default to **From skin** (`"@skin"`, D-07),
  drawn through `S.FontFlags` (`NS.GetFontFlags`), so the Skin tab's **Font outline**
  (`skin.outline`: All text, HUD text only, Off) decides the outline while a picked flag wins. **Ignore fonts** wins for the face: while it is on,
  `NS.MediaKey` answers the stored `font`, over the skin's `hud.font` and a font override, as the
  drag-strip label keeps its face. The library enforces it (LibKa0s v1.81.0, Skin minor 8): while
  the owner ignores fonts, `Resolve` answers the stored value for `hud.font` and `Token` answers
  nil, so `NS.MediaKey` keeps no check of its own, and it reports the face as the skin's only while
  the companion is on **and** the skin answers the token (the `skin=` column of `/at diagnostics`).
  `S.HudFont` draws the face, size, flags and shadow on one font object per string
  (`modules/Display.lua`), because a 12.0.7 client draws only a font object's shadow. The stored
  *Font shadow* row draws black at 1, -1.
- **Gloss** (cause A3). `S.BarGloss` draws a white shine over the fill's top half
  (`modules/Display.lua`), while the skin sets `bar.gloss` and the bar follows the skin's texture. Glass
  is the one shipped skin that does; Ka0s Default draws none.
- **The v8 step** (`NS.ResetProfileToSkin`, `core/Database.lua`). Existing profiles follow the skin,
  once per profile through `Skin.FollowOnce`, recorded in `skin.fullSkinReset`, from the ladder,
  every init and every profile event. It sets the eight companions and writes `"@skin"` to `fontFlags`; every stored color and
  pick is kept, and a companion turned off afterwards stays off. It never names a class toggle, a
  size or a `skin.ignore*` key.
- **The one-time reset** (the owner's O2). Schema v6 (`core/Database.lua`) sets every stored companion
  back on, once, on every stored profile, through `Skin.ResetToSkin`; the picks and the colors are
  kept, and a companion the player unticks afterwards stays off. On a real upgrade the visible
  reset comes from the defaults (rollout X3: the companions are new in this release and default
  on, so no pre-v6 profile stores one); v6 is the explicit, idempotent record of O2, a no-op unless
  a companion is stored. Under Ka0s Default that is a visible
  change on the bars (rollout X5): the Ka0s Default bar texture, no border (the skin's `None` style)
  and the skin's HUD face (Oxanium SemiBold through v1.81.0, Prototype since LibKa0s v1.82.0), in
  place of Blizzard Raid Bar, Blizzard Tooltip at 12 px and Friz Quadrata.
- **The drag strips** are built with `owner = addonName` (WidgetsDragHandle minor 6): their fill,
  edge, label and marks are the skin's and repaint on a switch. Since LibKa0s v1.81.0
  (WidgetsDragHandle minor 7) the label is drawn in the skin's body face (Prototype under Ka0s
  Default, where the template drew Friz Quadrata; *Ignore fonts* gives it the template back), and
  the tooltips' title, body and footer take the skin's `gtip.title` / `gtip.value` / `gtip.footer`
  (Ka0s Default's are the old literals). They sit on the HUD, a window, so they pass no `panel`
  flag and *Ignore settings panel* leaves them skinned (Ka0sAddonsCommonTasks D-01).
- **The library's surfaces.** The settings pages, the debug console and its copy window, and the perf
  panel are painted by the library for this owner, the settings pages only while **Ignore settings
  panel** is off; the windows wear the skin whatever that switch says. Since LibKa0s v1.81.0 every
  string the console and the perf panel draw (the console's title-bar labels and Diagnostics link,
  the panel's step and command columns) is in the skin's face and obeys **Ignore fonts**, and their
  resize grips take the skin's `icon.grip` (the client's art under Ka0s Default and WoW Default). The Appearance chrome block's four AceGUI widgets go through `NS.SkinPaintAce` after
  each `Create`, and the Profiles page's AceConfigDialog tree through `NS.SkinPaintAceTree` after each
  `Open`.
- **The first-run skin picker** (the owner's O3). `NS.MaybeShowSkinPicker` shows the library's picker
  (`O.SkinPicker`, OptionsSkinPicker 1) at the end of `OnEnable` and after every profile event while
  the profile's `skin.pickerSeen` is false and the addon stands up; in combat it waits for
  `PLAYER_REGEN_ENABLED`. `/at skin` (`NS.RunSkinVerb`, `O.SkinVerb`) shows the same picker on
  demand, whatever `pickerSeen` says. Since LibKa0s v1.83.0 it draws the Skin tab's rows under the
  skin list: Font and Texture (media pickers with a reset icon), Font outline and the Scope. A
  change only previews; **Apply** and the gear save it through
  `NS.WriteSkinChoice`, the gear opening General on its Skin tab, and the close control and Escape
  put the stored skin back. Every close the player makes sets `pickerSeen`. **The eye is unlock
  mode** (R6-PV, LibKa0s OptionsSkinPicker minor 11's `spec.preview`, `mode = "unlock"`): this addon
  has no window or test mode, so its surface is the unlocked bars and "hidden" means locked. A fresh
  show on locked bars unlocks them, the eye locks and unlocks them (lit while unlocked), and every
  close the player makes (Apply, Apply to all, the gear, the close control, Escape) puts back the
  lock it opened on. Each enter and exit is the `/at unlock` / `/at lock` row's own handler, the call
  the launcher's Lock entry makes, so the Lock frame checkbox, the launcher and the echo stay in
  step and the `locked` row still refuses an unlock in combat. Unlock is a stored setting: a /reload
  while the picker is up leaves the bars unlocked until `/at lock`. `NS.HideSkinPicker` (the
  stand-down, and first on every profile event) takes it down without marking it seen and moves no
  lock, except that a profile switch puts the lock back on the profile the picker opened on (raw,
  in `db.sv.profiles`, since that profile is no longer active).
- **EllesmereUI** (skinning-§5). The provider is the library's (`SkinEUI.lua`), and the TOC lists EllesmereUI under
  `## OptionalDeps`. With source `eui` and its gate holding, EllesmereUI's facade answers the tokens,
  the HUD's included; otherwise the addon wears its Ka0s skin and the Skin tab names the failing
  condition. Ka0s to EllesmereUI applies live; EllesmereUI back to Ka0s asks for a reload.
- **Not skinned** (skinning-§7): the Blizzard Settings window around the pages, the Reset-all
  `StaticPopup`, `GameTooltip`'s frame (the strip's tooltip lines are the widget's), the LibDBIcon
  minimap button and its tooltip, `ColorPickerFrame`, the About page logo,
  the class colors (game meaning) and the chat output (the cyan `[AT]` tag and the gold and gray
  lines slash-commands mandates).
- **Degraded.** Without the library `NS.Skin` answers every primitive as a no-op and every token as
  nil, so every media value resolves to the stored pick, the look this addon drew before skins;
  `tests/test_surface_parity.lua` holds the stub to the live facade. `tests/test_skinsetup.lua`,
  `test_skin_hud.lua`, `test_skin_flip.lua`, `test_skin_picker.lua`, `test_skin_notice.lua` and
  `test_skin_tools.lua` pin the rest.
