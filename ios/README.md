# Timetable for iPhone

A native version of the timetable site, with Home Screen and Lock Screen widgets. Needs iOS 26 or later.

- `TimetableCore/`: reads the feed, stores it, and answers questions about it. No UI. Run its tests on any computer with `swift test --package-path ios/TimetableCore`.
- `Sources/Timetable/`: the app.
- `Sources/TimetableWidget/`: the widgets.
- `Sources/TimetableUI/`: colours and shapes both use.

The app and widgets download `feed.ics`, which this repository refreshes every three hours.

## Build and install

With [xtool](https://github.com/xtool-org/xtool) set up and the iPhone connected, run `xtool dev` in this folder.
With a free Apple ID the app stops opening after 7 days. Run it again to renew it.

The widgets read the app's course choices through an App Group. xtool renames the group when it signs, so `TimetableStore.swift` looks the name up when the app runs.
