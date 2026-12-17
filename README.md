# TeckNo

TeckNo is a student shopping app for Android and iOS. Customers can browse
products, search and filter the catalog, save favorites, manage a cart, place
cash-on-delivery orders in TND, check order status, and leave a review after
ordering. Google Sheets and an Apps Script web app store the catalog, orders,
and reviews. An optional n8n assistant answers product and stock questions.
Desktop and web platform folders are retained only as Flutter scaffolding.

## Run the mobile app

Install Flutter and Android Studio, connect an Android device or start an
emulator, then run:

```powershell
flutter pub get
flutter devices
.\run_mobile.bat -d emulator-5554
```

The private JSON file is optional when the stock assistant is not configured.
See the sections below for Apps Script and assistant setup.

## Google Sheets product catalog

The app loads products from a read-only Apps Script JSON web app. It does not
access Google Sheets directly and does not contain Google credentials.

1. Open `google_apps_script/Code.gs` and copy its contents.
2. Open the spreadsheet and choose **Extensions → Apps Script**.
3. Paste the code into the Apps Script editor, replacing the starter code, and
   save the project.
4. For the first release, choose **Deploy → New deployment**. To update an
   existing release, open **Deploy → Manage deployments**, edit its web app,
   choose **New version**, and keep the existing `/exec` URL.
5. Click the gear icon, select **Web app**, and set **Execute as** to **Me**.
6. Set **Who has access** to **Anyone** so the catalog can be read and orders
   can be submitted without Google credentials. The GET response publishes
   only its explicit product-field allowlist from `Article Table ` and never
   includes order or customer data. On the first order, the script creates an
   `Order Table` tab with headers for the order ID, timestamp, status, product,
   quantity, unit price, order total, and customer contact and delivery details.
   Each product in a cart is saved as one row; rows for the same order share an
   order ID. `total_price_tnd` contains the full order total on each row. If the
   tab already exists, its first row must include its current columns; the script
   appends any new order columns automatically. Restrict access to this tab because it contains
   personal information. Orders are recorded as pending. To update progress,
   update the `status` cells on all rows for an order to `confirmed`,
   `processing`, `shipped`, `delivered`, or `cancelled`; customers can look up
   orders with the checkout email or phone number. Stock quantities are
   not decremented because the catalog schema provides availability, not a
   numeric inventory count.
7. Click **Deploy**, authorize the script when prompted, then copy the web app
   URL ending in `/exec`.
8. The deployed URL can be set as the app's default in
   `lib/config/app_config.dart`, or overridden when launching. If you created
   a new deployment URL, pass it for both catalog and checkout:

   ```powershell
   flutter run --dart-define="PRODUCTS_API_URL=https://script.google.com/macros/s/DEPLOYMENT_ID/exec" --dart-define="CUSTOMER_API_URL=https://script.google.com/macros/s/DEPLOYMENT_ID/exec"
   ```

Replace the example URL with the one from your deployment if overriding the
default. With the current deployment URL configured in `app_config.dart`, run
the app directly with:

   ```powershell
   flutter run
   ```

Without a configured URL, the app shows the bundled demo catalog with a notice.
The same deployment handles customer submissions, review submission, and order
status lookup. Redeploy the updated `Code.gs` as a new version to enable order
tracking in the app. To use a separate deployment,
set `CUSTOMER_API_URL` to its `/exec` URL. Deploy a new version of the Apps
Script after changing `Code.gs`: open **Deploy → Manage deployments**, edit the
existing web app deployment, choose **New version**, and click **Deploy**. This
updates the existing `/exec` URL used by the app. Creating a separate deployment
creates a different URL that must be configured in the app.

Checkout uses cash on delivery and collects no payment details. Orders are
marked `due_on_delivery`. The client sends a stable request ID and Apps Script
returns the existing order on retry, avoiding duplicate rows. The script
appends new order columns automatically and verifies displayed prices against
the live catalog. Redeploy the updated `Code.gs` as a new version before using
checkout.

Promotions count item units: for exactly two units, the lower-priced unit gets
20% off and delivery is 7 TND. For three or more units, the order gets 20% off
the subtotal and delivery is free. The cart, checkout, and Apps Script use the
same rules; the server-calculated subtotal, discount, delivery fee, and final
total are saved with the order.

## Stock assistant

The catalog includes a stock chat screen. The production webhook URL is set in
`lib/config/app_config.dart`. Add the rotated n8n Webhook Header Auth value once
to the local, Git-ignored `stock_agent.private.json` file:

```powershell
{
  "STOCK_AGENT_API_KEY": "YOUR_ROTATED_HEADER_AUTH_VALUE"
}
```

Connect an Android phone or start an Android emulator, then use **Run and Debug
→ TeckNo (Mobile)** in VS Code to start the app with the local config. From a
terminal, use:

```powershell
.\run_mobile.bat -d emulator-5554
```

Replace `emulator-5554` with the Android device ID shown by `flutter devices`.
Fully stop and relaunch after changing the key because Dart defines are
embedded at build time.

Create an Android release package with:

```powershell
flutter build apk --release --dart-define-from-file=stock_agent.private.json
```

iOS builds require macOS with Xcode installed. Select an iPhone or simulator
with `flutter devices`, then run `flutter run --dart-define-from-file=stock_agent.private.json`.

The example file is `stock_agent.private.example.json`. The private file is
excluded from Git. Override the webhook with `STOCK_AGENT_WEBHOOK_URL` only
when using another endpoint.

The webhook must accept JSON containing `message` and `sessionId`, authenticate
the `x-api-key` header, and return JSON with a non-empty `reply` string. The
Header Auth key is compiled into the Flutter app when passed with
`--dart-define`; it can be extracted from a distributed app. For a public
production release, put the credential behind a server-side proxy instead of
shipping the n8n key in the client.

## Android release signing

Release builds require a private signing keystore and `android/key.properties`.
Create and back up your keystore securely; do not commit it or its passwords.
The root `.gitignore` excludes `android/key.properties`, `.jks`, and `.keystore`
files. Configure `key.properties` with your own values:

```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=YOUR_KEY_ALIAS
storeFile=C:/path/to/your-upload-key.jks
```

Debug builds do not need this file. Release builds fail with a clear message
until a valid signing configuration and keystore are present.
