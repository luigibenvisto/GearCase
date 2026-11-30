# GearCase

An iPhone app for film crew to track camera gear and make a customs list in ATA carnet format in one tap.
GearCase is a working name.

## What the first version does

- **Gear:** add each piece with name, category, serial number, quantity, value, weight, country of origin, notes and a photo (camera or photo library). Search by name or serial number.
- **Kits:** group gear into cases or packages. Each kit shows total pieces, value and weight. One piece can be in several kits.
- **Customs list:** for a kit or for all gear. Rows follow the ATA carnet general list: item number, description with serial number, number of pieces, weight in kg, value and country of origin, with totals. It flags lines with a missing value, weight or origin. Share it as a PDF or a CSV spreadsheet.
- **Settings:** USD or EUR, and the holder name printed on the list.
- Everything stays on the phone. No account, no server.

Not in this version yet: Pro unlock and the 15 item free limit, Italian, serial number scan, insurance PDF with photos, Form 4457 layout, backup to a file.

## Try it on your Mac

1. Install Xcode 16 or newer from the Mac App Store.
2. Open `GearCase.xcodeproj`.
3. To use the simulator: pick an iPhone at the top of the window and press Run (the play button).
4. To use your own iPhone: plug it in, pick it at the top, open the GearCase target, Signing & Capabilities, and choose your Apple ID under Team. A free Apple ID works for your own phone; the app then expires after 7 days until you run it again. The paid Apple Developer Program is needed only for TestFlight and the App Store.
5. On first run, tap "Try it with sample gear" to see a filled in kit and its customs list.

## Layout

- `GearCase/`: the app screens and data (SwiftUI and SwiftData, iOS 17 and later).
- `Core/`: the customs list logic as a small Swift package with tests. The app compiles these same files. Run `swift test` inside `Core`.
- `.github/workflows/build.yml`: on every push, a GitHub Mac runs the tests and builds the app.
