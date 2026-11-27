# WatchHub — Flutter Watch Shopping App

A premium watch e-commerce mobile app built with Flutter, matching the
functional requirements: authentication, browsing with search & filters,
product details, cart, wishlist, profiles with order history & addresses,
reviews & ratings, customer support / FAQ, and an admin panel.

## Getting started

1. Install the Flutter SDK: https://docs.flutter.dev/get-started/install
2. From this folder, fetch dependencies:
   ```
   flutter pub get
   ```
3. Run on a connected device or emulator:
   ```
   flutter run
   ```

## Project structure

```
lib/
  main.dart                 App entry point, providers, theme
  theme/app_theme.dart      Colors, typography, component theming
  models/                   Watch, User, Review, CartItem, Order
  providers/                State management (auth, cart, wishlist, catalog)
  data/dummy_data.dart      Seed catalog, reviews, FAQs (stand-in backend)
  widgets/                  Reusable UI: cards, buttons, rating stars, etc.
  screens/
    splash_screen.dart
    auth/                   Login, signup, forgot password
    home/                   Bottom-nav shell, home/browse screen
    search/                 Search with filters & sort
    product/                Product detail with gallery
    reviews/                Reviews list + submit review
    cart/                   Cart + checkout
    wishlist/               Saved watches
    profile/                Profile, edit profile, addresses, order history
    support/                Live chat-style support, contact form, FAQ
    admin/                  Admin panel for listings & stock
```

## Notes on implementation

- State is managed with `provider` (ChangeNotifier) rather than a backend —
  `WatchProvider`, `CartProvider`, `WishlistProvider`, and `AuthProvider`
  simulate the real API calls described in the requirements
  (auth, catalog, cart, reviews) so the UI is fully interactive out of the box.
- Swap `data/dummy_data.dart` and the provider methods for real HTTP/Firebase
  calls when you're ready to connect a backend — the screens don't need to
  change, since they only depend on the provider interfaces.
- Following your instruction, the `const` keyword is used sparingly — only
  for the handful of immutable `Color` values in `app_theme.dart` where it's
  idiomatic — rather than being added throughout widget trees.
