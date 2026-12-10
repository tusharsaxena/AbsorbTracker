# 04 Execution plan: LibKa0s v1.130.1 -> v1.131.0

Nothing adopted, so no candidate commits. The one commit (`PF-RV-AT: re-vendor LibKa0s v1.131.0`) carries both payloads after the prune, the provenance line rolled (the `LibKa0s icons:` line kept), this bundle, and the PF-LK-04 characterization case in `tests/test_skin_picker.lua` (*a new profile closed with no choice keeps the client's default skin, worn and stored*: red under a profile default or `get` that answers anything but `Skin:DefaultSkin()`).
