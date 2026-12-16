# Changes

## Google Sheets catalog integration

- Added a read-only Google Apps Script endpoint template for the provided sheet ID and `Article Table ` tab.
- Restricted the public script response to the documented product fields.
- Set the user-provided deployment URL as the default `PRODUCTS_API_URL`, so plain `flutter run` loads the live catalog; `--dart-define` can still override it.
- Added `Product.fromJson` parsing for numeric or string IDs and prices.
- Added an HTTP API client and repository for catalog requests.
- Connected the home screen to the fetched catalog with loading, error, retry, empty, and no-results states.
- Added network photo loading with category-icon fallbacks.
- Displayed prices in TND and added brand/SKU details to the product page.
- Retained the existing responsive layout, navigation, styling, and favorites behavior.
- The bundled catalog remains available as a clearly labeled preview until `PRODUCTS_API_URL` is configured.
- Added deployment and app-run instructions to the README.

## Security and cleanup

- Require HTTPS for catalog API endpoints.
- Removed debug-key signing from Android release builds and require a private release keystore configuration.
- Ignore Android signing properties and keystore files in source control.
- Removed the unused `cupertino_icons` dependency and routed playground output through developer logging.
- Display the product source URL and replaced misleading/no-op cart interactions with an explicit unavailable notice.

## Customer data

- No checkout flow or secure backend currently exists, so customer details are not collected or submitted.
- Customer data must not be written directly to the User Table or exposed publicly.

## UI redesign

- Redesigned the catalog screen with a modern indigo, white, and soft-gray visual style.
- Added a search field that filters products by title.
- Added category chips with localized labels and working filtering.
- Reworked product cards with rounded containers, soft shadows, category visuals, ratings, prices, and favorites.
- Made the product grid responsive for mobile, tablet, and wide layouts.
- Added an empty-search state when no products match.
- Redesigned the product detail screen with responsive image and details sections.
- Improved stock status presentation and add-to-cart feedback.
- Updated the global Flutter theme, AppBar, input fields, and primary buttons.

## Code corrections

- Fixed `CustomScrollView` to use `slivers` instead of `children`.
- Fixed the category filter to use the currently filtered product list.
- Removed an unused import from the home screen.
- Corrected custom widget constructors for `ProductTitle`, `ProductImage`, `FavoriteButton`, and `RatingStars`.

## Tests

- Replaced the obsolete counter widget test with a catalog smoke test.
- Added coverage for initial catalog rendering and category filtering.
- Verified that `flutter test` passes.

## Validation

- `flutter analyze` reports no issues.
- `flutter test` passes.
