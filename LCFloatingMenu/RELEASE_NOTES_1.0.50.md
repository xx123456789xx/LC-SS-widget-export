# LCFloatingMenu 1.0.50

- Adapt to LiveContainer 3.8.18 UIAddOns: LCBootstrap sets guestAppInfo to the UIAddOns sentinel dictionary before loading host add-ons; normalise it to nil in LCOrbitHost so host-UI detection (isHostUI) works again. Fixes bead showing but host features (multitask, guest switching, plugin settings) dead on LC 3.8.18.
