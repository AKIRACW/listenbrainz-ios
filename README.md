# ListenBrainz for iOS (working title)

An open-source iPhone app for [ListenBrainz](https://listenbrainz.org), built
with SwiftUI and native iOS interface conventions.

> **Unofficial client.** This project is not affiliated with, endorsed by, or
> sponsored by MetaBrainz or ListenBrainz. "ListenBrainz" and "MusicBrainz"
> are trademarks of the MetaBrainz Foundation. The app name, repository name,
> and bundle identifier are working placeholders and may change before the
> first public release.

## Current status

Early development. The first screen being built is the **statistics page**:

- Enter any ListenBrainz username (remembered on device via `@AppStorage`)
- Pick a time range: this week/month/year, last week/month/quarter/year,
  last 6 months, or all time
- Listening activity bar chart (Swift Charts)
- Top artists, top albums (release groups, with Cover Art Archive thumbnails),
  and top tracks (recordings), each with listen counts
- Loading, error, and empty states (including the API's HTTP 204
  "statistics not computed yet" response), plus pull-to-refresh
- Simplified Chinese localization (`Localizable.xcstrings`); the interface
  follows the system language, with English as the development language

Statistics are public, so this screen needs no ListenBrainz user token.

**Playlist export** (to Apple Music, NetEase Cloud Music, QQ Music, etc.) is
shelved for now. The long-term goal is parity with the ListenBrainz website's
features, presented natively.

## Requirements

- Xcode 15 or later
- iOS 17.0 or later (deployment target)
- No third-party dependencies

## Getting started

1. Open `ListenBrainz.xcodeproj` in Xcode.
2. Select the **ListenBrainz** scheme and an iPhone simulator or device.
3. If building for a device, set your own development team under
   *Signing & Capabilities*. The bundle identifier
   (`io.github.akiracw.listenbrainz`) is a placeholder — change it to one
   under your control if Xcode reports a conflict.
4. Build and run (⌘R). Enter a ListenBrainz username and tap
   **Load Statistics**.
5. Run the unit tests with ⌘U.

## Unsigned IPA (sideloading)

Every push to `main` triggers the *Build unsigned IPA* GitHub Actions
workflow on a macOS runner. It builds the app with code signing disabled,
packages it as `ListenBrainz-unsigned.ipa`, and publishes it to the rolling
[unsigned-ipa prerelease](https://github.com/AKIRACW/listenbrainz-ios/releases/tag/unsigned-ipa).

The IPA is **not signed**. Re-sign it with your own certificate or
sideloading tool (for example AltStore or SideStore) before installing.
Your signing tool may also let you change the bundle identifier
(`io.github.akiracw.listenbrainz`) if needed.

## Architecture

```
ListenBrainz/
├── ListenBrainzApp.swift        App entry point
├── ContentView.swift            Root view (NavigationStack)
├── Features/
│   └── Stats/
│       ├── StatsView.swift      Statistics screen (SwiftUI + Swift Charts)
│       ├── StatsViewModel.swift @Observable view model, async/await
│       └── StatsRange.swift     API time ranges and their labels
├── Core/
│   ├── API/
│   │   └── ListenBrainzAPI.swift  Statistics API client
│   └── Models/
│       └── Statistics.swift       Decodable models for stats payloads
├── Assets.xcassets              App icon (placeholder) and accent color
└── Preview Content/             Preview assets
ListenBrainzTests/               JSON decoding and range tests
```

Views stay declarative; `StatsViewModel` owns loading/error/empty state and
calls `ListenBrainzAPI`, which is a small `URLSession`-based client with no
dependencies. Models tolerate missing, `null`, or empty-string MBID fields,
which the API returns for listens that could not be matched to MusicBrainz.

## API notes

- Base URL: `https://api.listenbrainz.org/1`
- Endpoints used:
  - `GET /stats/user/{username}/listening-activity?range=…`
  - `GET /stats/user/{username}/artists?range=…&count=25`
  - `GET /stats/user/{username}/release-groups?range=…&count=25`
  - `GET /stats/user/{username}/recordings?range=…&count=25`
- HTTP 204 means statistics have not been computed yet for that user/range;
  the app shows an empty state rather than an error. HTTP 404 is reported as
  "user not found".
- **Rate limits:** ListenBrainz asks clients to make at most one request per
  second and to send a descriptive `User-Agent`. The app sends
  `listenbrainz-ios/0.1.0 (https://github.com/AKIRACW/listenbrainz-ios)` and
  fetches the four statistics sections **sequentially** to avoid bursts.
  Please keep both behaviours in contributions, and update the `User-Agent`
  if the repository moves.
- Album thumbnails come from the Cover Art Archive:
  `https://coverartarchive.org/release/{caa_release_mbid}/{caa_id}-250.jpg`
  using the `caa_id` / `caa_release_mbid` fields in the release-group stats.
- No secrets or tokens are stored in this repository. If authenticated
  features are added later, each user will supply their own ListenBrainz
  token, stored on device in the Keychain — never committed to source.

## Roadmap

- [x] Project skeleton (SwiftUI, iOS 17, no dependencies)
- [x] Statistics page v1: activity chart, top artists/albums/tracks
- [ ] More statistics: daily activity, artist activity, music by decade,
      genre activity, artist origins/evolution, Year in Music
- [ ] Listen history and playing-now
- [ ] Playlists (view/create/edit)
- [ ] Recommendations and explore (fresh releases, LB Radio)
- [ ] Social: feed, followers/following, similar users
- [ ] Search and artist/release/recording pages
- [ ] Settings and account/token handling
- [ ] Playlist export to other platforms (shelved; revisit later)
- [ ] App icon and visual identity
- [ ] Decide final name and distribution (TestFlight / App Store)

## Contributing

Contributions are welcome. Please open an issue to discuss larger changes
first.

- Keep the app dependency-free unless there is a strong reason otherwise.
- Use native SwiftUI components and Swift Charts where possible.
- Respect the ListenBrainz API rate limits and `User-Agent` guidance above.
- Add or update unit tests for model decoding and other pure logic.
- Never commit tokens, signing certificates, or provisioning profiles.

## License

This project is licensed under the MIT License — see [LICENSE](LICENSE)
for details.
