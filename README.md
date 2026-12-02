# KnowOthers

Rate the people you actually know. Find people near you, confirm you know each other, then rate them on four things (personality, morals, attitude, style) and add tags like Respectful or Trustworthy.

Built with Flutter and Firebase (Auth, Firestore). Runs on Android and on the web.

## Try it

- Web app: https://b-fh-bbc87.web.app
- Same app on GitHub Pages: https://abdelrahman-moataz.github.io/KnowOthers/

Both use the same Firebase project (`b-fh-bbc87`), so accounts and data are shared.

## Screenshots

Sample data only (made-up people), taken from the web build.

| Sign in | Sign up | Home |
| :---: | :---: | :---: |
| <img src="docs/screenshots/login.png" width="240"> | <img src="docs/screenshots/signup.png" width="240"> | <img src="docs/screenshots/home.png" width="240"> |

| Person page | Profile and QR | Groups | Weekly board |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/person.png" width="180"> | <img src="docs/screenshots/profile.png" width="180"> | <img src="docs/screenshots/groups.png" width="180"> | <img src="docs/screenshots/board.png" width="180"> |

## Features

- Sign up and sign in with email and password, or Google, on an animated gradient login screen.
- Profile with a photo (resized to 256 px and stored inside Firestore, no paid Storage plan needed).
- Optional location sharing. Find people near you by distance, or see everyone when location is off.
- Know requests: you can rate someone only after you both confirm you know each other.
- Ratings on four categories (Personality, Morals, Attitude, Style) with stars, plus tags (Respectful, Trustworthy, Funny, Helpful, Reliable, Kind).
- Share your profile with a link or QR code: `https://b-fh-bbc87.web.app/?u=<uid>`.
- Report and block people. Blocked people are hidden both ways.
- Groups (Work, Gym, Neighbors, Other) with an invite code. Group members can rate each other inside the group.
- Weekly board: the top 10 most trusted people from ratings of the last 7 days.
- In-app notifications for new ratings and know requests.
- "Photo added" badge on profiles that have a photo.

Not included: phone number verification (needs a paid Firebase plan) and push notifications on the web.

## Run it locally

1. Install Flutter (3.x, Dart 3.5 or newer).
2. `flutter pub get`
3. `flutter run` for Android, or `flutter run -d chrome` for the web.

Android uses `android/app/google-services.json`. The web app uses the config in `lib/web_firebase_options.dart`.

## Firebase setup

See [FIREBASE_SETUP.md](FIREBASE_SETUP.md). In short: enable Email/Password (and Google) in Authentication, create Firestore, and publish `firestore.rules`.

Data layout (Firestore):

- `users/{uid}`: name, photoBase64, locationShared, lat, lng, ratingAvg, ratingCount, categoryAvg, tagCounts
- `ratings/{raterId_rateeId}`: scores, tags, optional groupId
- `knows/{uidA_uidB}`: know request between two people (pending or accepted)
- `blocks/{blocker_blocked}` and `reports/{id}`
- `groups/{id}`: name, type, ownerId, code, members
- `notifications/{id}`

The published rules also keep the older apps that share this Firebase project working.

## Deploy the web app

```
flutter build web --release
firebase deploy --only hosting,firestore:rules --project b-fh-bbc87
```

For GitHub Pages, build with `--base-href /KnowOthers/` and publish `build/web` to the `gh-pages` branch.

## Project layout

- `lib/pages`: screens (sign in, home list, person page, profile, groups, board, notifications)
- `lib/cubits`: state (auth, discovery, ratings, user)
- `lib/services`: location and social (know requests, blocks, reports)
- `lib/models`: `AppUser`
- `firestore.rules`: Firestore security rules
