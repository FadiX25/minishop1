# MiniShop — presentation brief

## Elevator pitch

MiniShop is a Flutter shopping app for browsing a small retail catalog, saving
favorite products, building a cart, and sending a pending order to the shop. It
also includes an AI stock assistant that answers product questions through an
n8n webhook.

## The problem it addresses

Customers need a simple way to discover products, compare basic details, check
availability, and contact the shop with an order. MiniShop puts those steps in
one mobile-friendly interface and gives shoppers a conversational way to ask
about stock.

## Main features

- **Live product catalog:** Loads product data from a Google Sheet through a
  Google Apps Script JSON endpoint. A bundled demo catalog is available as a
  fallback when the catalog endpoint is not configured.
- **Product discovery:** Responsive product grid, category chips, search across
  product name, description, brand, and SKU, sorting by price or name, and an
  in-stock filter.
- **Product details:** Product image with fallback, description, price in TND,
  brand/SKU, availability, and source URL.
- **Persistent favorites:** Customers can favorite products and revisit them in
  a dedicated screen. Favorites are saved locally on the device.
- **Persistent shopping cart:** Add products, change quantities, remove items,
  and see the estimated total. Cart contents persist locally between app
  launches.
- **Checkout and order capture:** Collects customer name, email, phone, and
  delivery address. The customer acknowledges how these details will be used.
  Orders are sent to Apps Script and are recorded with a generated order ID and
  `pending` status.
- **AI stock assistant:** In-app chat sends a message and session ID to an n8n
  production webhook and displays the assistant's reply. The session ID supports
  follow-up questions in the same chat session.
- **Appearance and layouts:** Light and dark themes, responsive layouts, and a
  product grid that adapts to screen width.

## Typical customer journey

1. Open the catalog and browse or search for a product.
2. Filter by category or availability, or sort the results.
3. Open a product to review its details and add it to favorites or the cart.
4. Adjust cart quantities and review the estimated total.
5. Enter contact and delivery details, acknowledge the data-use notice, and
   submit the order.
6. Receive an order ID in the app; the shop follows up to complete the order.
7. Alternatively, open **Assistant stock** and ask a product availability
   question in natural language.

## Screens to show in a presentation

| Screen | What it demonstrates |
| --- | --- |
| Home/catalog | Search, category filters, sort, availability filter, favorites, cart, theme switch, and AI assistant entry |
| Product details | Product information, availability, source, and add-to-cart action |
| Favorites | Saved products available again after reopening the app |
| Cart | Quantity controls, removal, availability warning, and estimated total |
| Checkout | Customer information, consent notice, order submission, and order ID |
| Stock assistant | Conversational product questions connected to n8n |

## How the app is built

- **Client:** Flutter and Dart, with a shared interface for mobile and other
  configured Flutter targets.
- **Catalog:** Google Sheets stores product data; Apps Script exposes the
  catalog as JSON; the Flutter API client parses it into product models.
- **Order capture:** The app posts cart and customer details to Apps Script.
  Apps Script checks products and current prices, then writes order rows into
  the `Order Table` tab.
- **Local persistence:** `shared_preferences` stores favorite product IDs and
  cart quantities on the device.
- **AI integration:** The chat screen calls an n8n webhook over HTTPS using a
  JSON message/session payload and an `x-api-key` header.

## Data written for an order

Each product line is saved as a row. Rows from the same cart share an order ID
and timestamp and include product ID/name, quantity, unit price, customer
contact and delivery details, and pending status. The current Apps Script writes
the full order total in `total_price_tnd` on each row, so that column should not
be summed across rows for a multi-product order.

## Current scope and limitations

- Checkout records a **pending order request**. The app does not take payment,
  provide order-history tracking, or manage fulfillment.
- The catalog exposes availability as a status, but the app does not reserve or
  decrement a numeric stock quantity. Multiple orders can therefore exceed
  actual stock unless the shop reconciles orders manually.
- Favorites and cart contents are stored on one device; they are not linked to
  an account or synchronized between devices.
- The AI assistant requires an active n8n production webhook and a configured
  API key. The webhook should return JSON containing a non-empty `reply` field.
- A key embedded in a distributed Flutter app can be extracted. Use a
  server-side proxy for a public production release rather than shipping the
  n8n credential in the client.
- Order capture depends on deploying the matching Apps Script version and
  having the expected `Order Table` headers. The live catalog was reachable,
  but checkout POST behavior has not been verified end to end.
- Remote ratings and numeric stock counts are not currently fully represented
  by the Flutter product model.
- Some French strings in the source appear to have character-encoding issues;
  review the UI text before a public presentation or release.

## Suggested slide outline

1. **MiniShop:** the shopping experience and its goal.
2. **Customer need:** product discovery, availability questions, and order
   contact in one place.
3. **Explore:** catalog, search, categories, sorting, and product details.
4. **Save and shop:** persistent favorites and multi-product cart.
5. **Order:** checkout details, order ID, and shop follow-up.
6. **Ask the assistant:** in-app chat connected to the n8n stock workflow.
7. **Technology:** Flutter, Google Sheets, Apps Script, local preferences, and
   n8n.
8. **Next steps:** payment, stock reservation, order tracking, secure AI proxy,
   and final integration validation.

## Short live-demo script

1. Search for a product and filter the catalog.
2. Open a product, favorite it, and add it to the cart.
3. Add another product, adjust a quantity, and show the estimated total.
4. Open the stock assistant and ask whether a named product is available.
5. Show checkout and explain that a successful submission creates a pending
   order for the shop to follow up.

## Development check

Flutter static analysis has passed. Automated tests and a live order submission
were not run as part of this presentation summary.
