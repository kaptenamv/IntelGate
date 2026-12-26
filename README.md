# IntelGate

**[Download IntelGate free](https://www.getly.store/product/download-macos-installer-for-intel-mac-bootable-usb-creator-intelgate)**

Download the right macOS installer for your Intel Mac, with clear warnings and a bootable USB creator.

![IntelGate](screenshots/screenshot-1.webp)
![IntelGate](screenshots/screenshot-2.webp)

## What it does

- Detects your Intel Mac model and your current macOS
- Shows which macOS versions fit your Mac
- Clear, honest warnings before you download
- Download size shown for every version
- Official versions: open them in the App Store, or download them in the app
- Unsupported versions: one button downloads OpenCore Legacy Patcher, with the 3 steps shown
- Preview any Intel model to check compatibility before you download
- Create a bootable USB installer, with a clear erase warning

## Please read before downloading

- Intel Macs only for downloading. On Apple Silicon, IntelGate works as a compatibility preview only.
- Not every Intel model supports every macOS version. IntelGate shows you the truth for your model.
- Creating a bootable USB erases that USB drive.
- Always back up your Mac before installing a new macOS.

## Build from source

    swiftc -parse-as-library main.swift -o IntelGate -framework SwiftUI -framework AppKit

## License

MIT. Free, no subscription, no account.

Made by KAPTEN AMV.
