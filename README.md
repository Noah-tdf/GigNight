# GigNight — Concert & Event Organizer

<p align="center">
  <img src="docs/screenshots/01-lineup.png" width="200">
  <img src="docs/screenshots/04-detail.png" width="200">
  <img src="docs/screenshots/05-forecast-playlist.png" width="200">
  <img src="docs/screenshots/06-share-ticket.png" width="200">
</p>

> 420-N52-LA Mobile Application Development 2: iOS — Final Project
> Champlain College Saint-Lambert · Instructor: Morteza Khanjanzadeh

## Team members

- **Ryan Liautaud**
- **Noah Bouffard**

## Project purpose

Concert tickets end up scattered across emails, screenshots, Ticketmaster accounts and group chats — and once the show is over, the memory is gone too.

**GigNight** keeps every concert, festival and live event in one place. Users save the shows they plan to attend (artist, venue, date, ticket, seat, who's coming), track each one from **Interested → Tickets Bought → Attended**, get reminded before doors open, and afterwards keep a personal concert history with ratings, notes and photos.

To make adding shows effortless, GigNight can **read a ticket photo with AI**, **discover real upcoming concerts** near you, and automatically pulls **album artwork, song previews and the show-day weather**.

## Main features

| # | Feature | What it does |
|---|---|---|
| 1 | **Event organizer** | Create, view, edit and delete shows. Status tracker (Interested → Got Tickets → Went), seat/section/price, companions, month-grouped lineup with filters, a live countdown to the next show. |
| 2 | **Artists & venues** | Manage artists and venues (two more `@Model` types) and see every linked show. Venues are found with Apple Maps search. Artists get real album artwork automatically. |
| 3 | **Reminders & calendar** | Local notifications before each show (1 hour → 1 week), and one-tap *Add to Calendar* with EventKit. |
| 4 | **Tickets & memories** | Attach a ticket screenshot; after the show add a star rating, notes and a photo roll. Export a story-sized **shareable ticket image**. |
| 5 | **Map & stats** | All venues on a 3D MapKit map; Swift Charts for shows per year, most-seen artists and money spent. |

### API & AI enhancements

| Feature | Service | Key needed? |
|---|---|---|
| ✨ **Smart Add — scan a ticket or poster** (photo or camera) → Gemini extracts artist, venue, date, seat and price → review and save | Google Gemini (free tier) | Yes (free) |
| ✨ **Smart Add — describe a show** in plain words ("SZA at Scotiabank Arena Feb 28, section 204, paid $145") → a complete event | Google Gemini (free tier) | Yes (free) |
| 🎟 **Discover** real upcoming concerts in your city with photos, prices and venues → add to the lineup in one tap | Ticketmaster Discovery API | Yes (free) |
| 🖼 **Album artwork** on posters, cards and artist pages, cached offline in SwiftData | iTunes Search API | No |
| 🎧 **Pre-show playlist** — the artist's top songs with 30-second previews | iTunes Search API + AVFoundation | No |
| ☁️ **Show-day forecast** for shows in the next 16 days | Open-Meteo | No |

## Technologies used

- **SwiftUI** — the entire UI, custom shapes (`TicketShape`), `Canvas` generative posters, `TimelineView`, `ImageRenderer`
- **MVVM** with the Observation framework (`@Observable` ViewModels)
- **SwiftData** — `Event`, `Artist`, `Venue`, `EventPhoto` with relationships and cascade/nullify delete rules
- **NavigationStack** with typed `navigationDestination`s, **sheets** for create/edit/AI/settings flows
- **URLSession + async/await + Codable** for every REST API
- **Google Gemini** structured JSON output (`responseSchema`)
- **MapKit** (map, annotations, `MKLocalSearch`) · **Swift Charts** · **UserNotifications** · **EventKitUI** · **PhotosUI** · **AVFoundation** · **Keychain (Security)**

## Architecture

```
GigNight/
├── App/          GigNightApp, RootView (tabs, navigation destinations)
├── Models/       Event, Artist, Venue, EventPhoto (@Model), EventStatus, EventDraft
├── Data/         LibraryRepository (find-or-create, store operations), SampleData
├── ViewModels/   One @Observable ViewModel per screen (Lineup, EventEditor, EventDetail,
│                 Stats, Library, Discover, SmartAdd, Settings, Map, ...)
├── Views/        SwiftUI screens grouped by feature + reusable Components
├── Services/     ReminderService, ArtworkService, PreviewPlayer, VenueLocator, AppSettings
│   └── API/      HTTPClient, ITunesService, GeminiService, TicketmasterService, WeatherService
└── Theme/        Colors, typography, formatting helpers
```

```mermaid
flowchart LR
    V[Views<br/>SwiftUI] -->|bind / call| VM[ViewModels<br/>@Observable]
    VM --> R[Data layer<br/>LibraryRepository]
    VM --> S[Services]
    R --> SD[(SwiftData<br/>Event · Artist · Venue · EventPhoto)]
    S --> API[HTTPClient<br/>URLSession + Codable]
    API --> G[Gemini]
    API --> TM[Ticketmaster]
    API --> IT[iTunes]
    API --> OM[Open-Meteo]
```

Views hold no business logic: they read from `@Query` and ViewModels, and call ViewModel methods for actions (save, delete, import photos, run AI, search). Networking runs off the main thread with `async/await`; errors are surfaced as readable messages (`APIError`).

## Run / setup instructions

1. **Requirements:** macOS with **Xcode 26** (iOS 17+ deployment target).
2. Clone the repository:
   ```bash
   git clone https://github.com/Noah-tdf/GigNight.git
   ```
3. Open `GigNight.xcodeproj`.
4. Choose an iPhone simulator (e.g. iPhone 17 Pro) and press **⌘R**.
5. To run on a real iPhone: select the **GigNight** target → *Signing & Capabilities* → pick your Team.

The first launch loads a sample lineup (with real artwork downloaded from iTunes) so every screen has content. *Settings → Reload Sample Lineup* restores it at any time.

No third-party packages are used — only Apple frameworks.

## API / AI setup instructions

iTunes, Open-Meteo and MapKit work out of the box. Two features need a **free** key, which you enter **inside the app** — nothing is stored in the source code or this repository.

### Google Gemini (Smart Add)

1. Go to <https://aistudio.google.com/apikey> and sign in with a Google account.
2. Click **Create API key** (free tier — **do not enable billing**).
3. In GigNight tap the **⚙︎ gear** on the Lineup screen → paste the key under **AI · Google Gemini**.
4. Tap **Test Connection** → *Connected*.
5. Default model: `gemini-3.5-flash-lite` (editable in Settings if Google renames models).

### Ticketmaster (Discover)

1. Create a free account at <https://developer.ticketmaster.com> → **My Apps**.
2. Copy the **Consumer Key**.
3. In GigNight → Settings → paste it under **Discover · Ticketmaster**, set your home city, and tap **Test Connection**.

Without a key, Discover shows a built-in list of featured Montréal shows (`Data/FeaturedShows.swift`) with real album art from iTunes, so the screen always works.

### Key security

- Keys are saved in the **iOS Keychain** (`Services/AppSettings.swift`) on the device only.
- No key, `.plist` or `.xcconfig` with secrets is committed; `.gitignore` also excludes common secret files.

## Screenshots

| Lineup | Smart Add (AI) | Event detail | Forecast & playlist |
|---|---|---|---|
| <img src="docs/screenshots/01-lineup.png" width="180"> | <img src="docs/screenshots/03-smart-add.png" width="180"> | <img src="docs/screenshots/04-detail.png" width="180"> | <img src="docs/screenshots/05-forecast-playlist.png" width="180"> |

| Share ticket | Stats | Map | Library |
|---|---|---|---|
| <img src="docs/screenshots/06-share-ticket.png" width="180"> | <img src="docs/screenshots/07-stats.png" width="180"> | <img src="docs/screenshots/08-map.png" width="180"> | <img src="docs/screenshots/09-library.png" width="180"> |

## Presentation & demo video

- Project pitch: [`docs/GigNight-Pitch.pptx`](docs/GigNight-Pitch.pptx)
- Demo video (1:44): [`docs/GigNight-Demo.mp4`](docs/GigNight-Demo.mp4)
