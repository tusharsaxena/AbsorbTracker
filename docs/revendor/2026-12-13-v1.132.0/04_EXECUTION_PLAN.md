# 04 Execution plan: LibKa0s v1.131.1 -> v1.132.0

1. **Re-vendor commit** (`RV-AT: re-vendor LibKa0s v1.132.0`): both payloads after the prune, the provenance line rolled (the `LibKa0s icons:` line kept), the blocker re-pin in `tests/test_schema.lua` (*item 020: the Appearance and Master controls words*, red on the copy, green on the new sentence), this bundle and the v1.131.1 span back-fill.
2. **LK-138 guard** (same commit): `tests/test_sample_names.lua` gains *the unlocked preview and the sim draw no real name or realm (LibKa0s#138)*. Its control plants the sentinel name on the Player bar's value text and asserts one leak, so the case is red under any test- or sim-mode label that draws the player's name.
3. **LibKa0s#135 rows** (second commit, `RV-AT: LibKa0s#135 rows S-1, S-3, S-7`):
   - S-1: test first, `tests/test_skin_picker.lua` *General's Defaults keeps skin.pickerSeen* (red under `skin.pickerSeen` out of `resetExempt`), then `settings/Schema.lua` `resetExempt`, `settings/OptionsSetup.lua` `survivesEveryReset` and the `settings/General.lua` row comment. Smoke SKIN-50.
   - S-3: `docs/ARCHITECTURE.md`'s `localization-§1` row and the `locales/enUS.lua` header list the sim strip, sim help, skin help and perf refusal keys; `enUS.lua` gains the sim help key.
   - S-7: `tests/test_units.lua`'s three comments say "every appearance key" / `#APPEARANCE_KEYS` / "every other key".
