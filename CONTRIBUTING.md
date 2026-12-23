# Contributing to Keychron Lights

Thanks for wanting to help make Keychron Lights better! 🎉

## Reporting bugs or suggesting features

- Open an [issue](https://github.com/dwightrockwood-source/keychron-lights/issues) and describe what happened.
- Include your macOS version, your Mac model, your keyboard model and firmware version, and whether it was connected by cable, 2.4 GHz, or Bluetooth.
- Screenshots help a lot.

## Pull requests

1. Fork the repo and create a branch for your change.
2. Build and test locally:
   ```bash
   ./build.sh
   open "build/Keychron Lights.app"
   ```
3. Keep the existing look and feel, and keep changes focused.
4. Keep the keyboard communication safe: only lighting commands, never firmware, bootloader, reset, or keymap commands.
5. Please don't commit secrets, signing keys, certificates, or personal settings.
6. Open a pull request with a short description of what changed and why.

## Code style

- Swift 5 + SwiftUI/AppKit, targeting macOS 14.2 on Apple Silicon.
- Prefer simple, readable code and native macOS controls.

By contributing, you agree that your contributions are licensed under the [MIT License](LICENSE).
