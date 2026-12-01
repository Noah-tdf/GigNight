# GigNight – Concert & Event Organizer

Ryan Liautaud & Noah Bouffard

SwiftUI + SwiftData iOS app for organizing the concerts, festivals and live events you plan to attend.

## Run it
1. Open `GigNight.xcodeproj` in Xcode 26.
2. Pick an iPhone simulator and press ⌘R.
3. To run on a real iPhone: select the **GigNight** target → *Signing & Capabilities* → choose your Team.

The first launch loads a sample lineup so every screen has content.

## Features
| Feature | Where |
| --- | --- |
| Event organizer (add / view / edit / delete, status Interested → Tickets Bought → Attended) | `Features/Lineup`, `Features/EventDetail` |
| Artists & venues with every linked show | `Features/Library` |
| Local reminders + Add to Calendar | `Services/ReminderService.swift`, `Services/CalendarEventSheet.swift` |
| Ticket photo, memories (photos, rating, notes) | `Features/EventDetail` |
| Venue map (MapKit) & stats (Swift Charts) | `Features/Map`, `Features/Stats` |

## Structure
- `Models/` – SwiftData models: `Event`, `Artist`, `Venue`, `EventPhoto`
- `Theme/` – colors, poster/mono type, formatting helpers
- `Components/` – generated poster art, ticket shapes, shared rows
- `Services/` – notifications, calendar, image compression

Requires iOS 17+. Uses only Apple frameworks: no third-party packages.
