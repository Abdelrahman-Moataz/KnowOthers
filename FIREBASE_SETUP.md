# Firebase setup for KnowOthers

1. Firebase console > project `b-fh-bbc87` > Authentication: enable the sign-in method the app uses.
2. Firestore Database: create it if missing, then publish `firestore.rules` (Rules tab, paste, Publish).
3. Storage: not needed. Profile photos are saved inside Firestore (field `photoBase64` on `users/{uid}`, resized to 256px), so no Blaze plan is required.
4. Android: `android/app/google-services.json` is already in the repo. Add your debug SHA-1 in Project settings if phone auth or Google sign-in is used.
5. iOS: add an iOS app in Firebase, download `GoogleService-Info.plist` into `ios/Runner/`, and add `NSLocationWhenInUseUsageDescription` to Info.plist.
6. Run `flutter pub get` then `flutter run`. The first launch asks for location permission.

Data layout:
- `users/{uid}`: name, photoUrl, locationShared, lat, lng, ratingAvg, ratingCount, categoryAvg
- `ratings/{raterId_rateeId}`: one doc per rater and ratee
- People with `locationShared == false` show to everyone with a "Location off" tag.
