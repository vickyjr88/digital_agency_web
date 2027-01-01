# Volt254 app

Flutter app for [volt254.co.ke](https://volt254.co.ke). It reads the same public API as the web shop
(`https://dexter-api.vitaldigitalmedia.net/api`) and needs no sign-in.

## What it does

- **Shop:** every store's products, with search (best match first), categories, sorting and endless scrolling.
- **Product:** pictures, options with their own prices, stock, description, share link, save to wishlist.
  Priced items go in the cart; "price on request" items open a WhatsApp chat with the store.
  Digital products open their page on volt254.co.ke to buy there.
- **Stores:** all stores with product counts; each store's page with its products, categories, search and a WhatsApp button.
- **Cart and checkout:** kept on the phone. Checkout saves the order with `POST /orders/whatsapp` (the web cart's endpoint),
  shows the order reference and opens WhatsApp with the order written out, one message per store.
  Name, phone and delivery area are remembered for next time.
- **Travel:** car hire from Garime and short stays from Mahali Stays, with the same filters as the web pages
  (`/travel/car-hire`, `/travel/stays`), including Garime's out-of-town rate. Booking opens the partner's site.
- **Saved:** wishlist kept on the phone, refreshed from the shop when opened.
- **Sell:** a signed-in seller sees their products (`GET /products/my-products`) and adds new ones with the web form's
  fields and checks (`POST /products/`), picking the shop when they have more than one (`GET /brand-profiles/my-profiles`).
  Pictures come from the gallery or camera, scaled to 2000 px, and upload one by one (`POST /products/{id}/upload-image`);
  the first is the main picture. A seller with no shop is sent to set one up on volt254.co.ke. Digital products, variants
  and editing are still web-only.
- Counts views, cart adds, WhatsApp taps, searches and travel taps with the web shop's own analytics endpoints
  (`/events`, `/events/travel`), so they show in the admin analytics.

Android id and iOS bundle id: `ke.co.volt254.app`.

## Develop

```sh
flutter pub get
flutter analyze
flutter test          # 98 tests, no network needed
flutter run           # or: flutter run --dart-define=VOLT_API=https://another-host/api
```

## Release signing (Android)

The release is signed with the **same upload key as the Drip Emporium app**, using the same four settings that
app's build reads: `storeFile`, `storePassword`, `keyAlias`, `keyPassword`. The build looks for them in
`android/key.properties` first (never committed), then in Gradle properties such as `~/.gradle/gradle.properties`.
A relative `storeFile` is read from `android/app`, as in the Drip Emporium build. If the settings are missing,
a release build stops with a message rather than producing an unsigned or debug-signed file.

```sh
flutter build appbundle --release   # build/app/outputs/bundle/release/app-release.aab (for Play)
flutter build apk --release         # build/app/outputs/flutter-apk/app-release.apk (to install directly)
```

Bump `version:` in `pubspec.yaml` (`1.0.0+1` → `1.0.1+2`) before each new upload.

## Push notifications

Firebase Cloud Messaging, Android first. `lib/firebase_options.dart` holds the Volt254 Firebase
project's public client settings; while it is `null` the app runs without push. The app asks once
on first open (Android 13+), signs the phone up at `POST /api/push/devices`, links it to the
account on sign-in and unlinks it on sign-out. A notification's `link` (a volt254.co.ke address)
opens the matching screen. Notifications arrive on the `volt254_default` channel, made in
`MainActivity.kt`. iPhone push needs an APNs key from a paid Apple developer account.
Notifications are written and sent from the website admin, under Push notifications.
