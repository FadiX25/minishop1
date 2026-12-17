const SPREADSHEET_ID = '1E7mFR9Xv-fSp5xJ8XO3K7RZhW397uK8KGhg93Fmqcuw';
const PRODUCT_SHEET_NAME = 'Article Table ';
const ORDER_SHEET_NAME = 'Order Table';
const REVIEW_SHEET_NAME = 'Reviews Table';
const REVIEW_HEADERS = ['product_id', 'order_id', 'rating', 'comment', 'created_at'];
const ORDER_HEADERS = [
  'order_id',
  'created_at',
  'status',
  'product_id',
  'product_name',
  'quantity',
  'unit_price_tnd',
  'total_price_tnd',
  'email',
  'first_name',
  'last_name',
  'phone_number',
  'delivery_address',
  'request_id',
  'payment_method',
  'payment_status',
  'subtotal_tnd',
  'discount_tnd',
  'delivery_fee_tnd'
];

function doGet() {
  const productFields = [
    'id', 'name', 'description', 'price_tnd', 'category', 'image_url',
    'sku', 'brand', 'availability'
  ];
  const ss = SpreadsheetApp.openById(SPREADSHEET_ID);
  const sheet = ss.getSheetByName(PRODUCT_SHEET_NAME);
  if (!sheet) throw new Error(`Sheet "${PRODUCT_SHEET_NAME}" was not found.`);

  const rows = sheet.getDataRange().getValues();
  const headers = rows.shift() || [];
  const headerIndexes = Object.fromEntries(
    headers.map((header, index) => [String(header).trim(), index])
  );
  const missingFields = productFields.filter(field => headerIndexes[field] === undefined);
  if (missingFields.length) throw new Error(`Missing product columns: ${missingFields.join(', ')}`);

  const reviewsByProduct = getReviewsByProduct(ss);
  const products = rows
    .filter(row => row[headerIndexes.id] !== '' && row[headerIndexes.id] != null)
    .map(row => {
      const product = Object.fromEntries(productFields.map(field => [
        field,
        row[headerIndexes[field]] == null ? '' : row[headerIndexes[field]]
      ]));
      if (isPhone(product.category, product.name)) {
        product.description = phoneDescription(product);
      }
      const productReviews = reviewsByProduct[String(product.id)] || [];
      product.review_count = productReviews.length;
      product.rating = productReviews.length
        ? productReviews.reduce((sum, review) => sum + review.rating, 0) / productReviews.length
        : '';
      product.reviews = productReviews.slice(0, 10);
      return product;
    });
  return jsonOutput(products);
}

function isPhone(category, name) {
  return /phone|smartphone|mobile|telephone|téléphone/i.test(`${category} ${name}`);
}

function phoneDescription(product) {
  const brand = clean(product.brand);
  const name = clean(product.name);
  const details = clean(product.description);
  const identity = [brand, name].filter(Boolean).join(' ');
  const opening = identity ? `Découvrez ${identity} chez TeckNo.` : 'Découvrez ce smartphone chez TeckNo.';
  const original = details && details.toLowerCase() !== name.toLowerCase() ? ` ${details}` : '';
  return `${opening}${original} Consultez la disponibilité et les avis clients avant de commander.`;
}

function doPost(e) {
  try {
    const parameters = e && e.parameter ? e.parameter : {};
    if (clean(parameters.action) === 'create_review') return createReview(parameters);
    if (clean(parameters.action) === 'get_order_status') return getOrderStatus(parameters);
    const required = ['email', 'first_name', 'last_name', 'phone_number', 'delivery_address', 'items', 'request_id', 'payment_method'];
    const missing = required.filter(field => !String(parameters[field] || '').trim());
    if (missing.length) throw new Error(`Missing order fields: ${missing.join(', ')}`);

    const email = clean(parameters.email);
    if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) throw new Error('A valid email address is required.');
    const firstName = clean(parameters.first_name);
    const lastName = clean(parameters.last_name);
    const phoneNumber = clean(parameters.phone_number);
    const deliveryAddress = clean(parameters.delivery_address);
    const requestId = clean(parameters.request_id);
    if (!/^[A-Za-z0-9-]{10,80}$/.test(requestId)) throw new Error('A valid request ID is required.');
    const paymentMethod = clean(parameters.payment_method);
    if (paymentMethod !== 'cash_on_delivery') throw new Error('Unsupported payment method.');
    if (firstName.length > 80 || lastName.length > 80 || phoneNumber.length > 32 || deliveryAddress.length > 300) {
      throw new Error('Customer details exceed the allowed field lengths.');
    }
    const requestedItems = JSON.parse(parameters.items);
    if (!Array.isArray(requestedItems) || requestedItems.length < 1 || requestedItems.length > 30) {
      throw new Error('An order must contain between 1 and 30 products.');
    }

    const spreadsheet = SpreadsheetApp.openById(SPREADSHEET_ID);
    const orderItems = requestedItems.map(item => {
      const productId = clean(item && item.product_id);
      const quantity = Number(item && item.quantity);
      if (!productId || !Number.isInteger(quantity) || quantity < 1 || quantity > 99) {
        throw new Error('Every product needs a valid ID and a quantity between 1 and 99.');
      }
      const product = findProduct(spreadsheet, productId);
      if (!product) throw new Error(`Product ${productId} is no longer in the catalog.`);
      if (isUnavailable(product.availability)) throw new Error(`${product.name} is currently unavailable.`);
      const unitPrice = Number(String(product.price_tnd).replace(',', '.'));
      if (!Number.isFinite(unitPrice) || unitPrice < 0) throw new Error(`The price for ${product.name} is invalid.`);
      const displayedPrice = Number(String(item.unit_price_tnd).replace(',', '.'));
      if (!Number.isFinite(displayedPrice) || Math.abs(displayedPrice - unitPrice) > 0.01) {
        throw new Error(`The price for ${product.name} changed. Refresh the catalog and review your cart.`);
      }
      return { product, quantity, unitPrice };
    });
    const subtotal = roundMoney(orderItems.reduce(
      (sum, item) => sum + item.unitPrice * item.quantity, 0
    ));
    const unitCount = orderItems.reduce((sum, item) => sum + item.quantity, 0);
    const unitPrices = [];
    orderItems.forEach(item => {
      for (let i = 0; i < item.quantity; i++) unitPrices.push(item.unitPrice);
    });
    unitPrices.sort((a, b) => a - b);
    let discount = 0;
    let deliveryFee = unitCount === 0 || unitCount >= 3 ? 0 : 7;
    if (unitCount >= 3) discount = roundMoney(subtotal * 0.20);
    else if (unitCount === 2) discount = roundMoney(unitPrices[1] * 0.20);
    const orderTotal = roundMoney(subtotal - discount + deliveryFee);

    const lock = LockService.getScriptLock();
    lock.waitLock(10000);
    try {
      let sheet = spreadsheet.getSheetByName(ORDER_SHEET_NAME);
      if (!sheet) sheet = spreadsheet.insertSheet(ORDER_SHEET_NAME);
      if (sheet.getLastRow() === 0) sheet.appendRow(ORDER_HEADERS);
      else ensureOrderHeaders(sheet);
      const headers = sheet.getRange(1, 1, 1, sheet.getLastColumn()).getValues()[0]
        .map(header => String(header).trim());
      const requestIdColumn = headers.indexOf('request_id') + 1;
      if (sheet.getLastRow() > 1) {
        const requestIds = sheet.getRange(2, requestIdColumn, sheet.getLastRow() - 1, 1).getDisplayValues();
        const existingIndex = requestIds.findIndex(row => row[0] === requestId);
        if (existingIndex >= 0) {
          const orderIdColumn = headers.indexOf('order_id') + 1;
          const existingOrderId = sheet.getRange(existingIndex + 2, orderIdColumn).getDisplayValue();
          return jsonOutput({ success: true, order_id: existingOrderId, duplicate: true });
        }
      }

      const orderId = Utilities.getUuid();
      const createdAt = new Date();
      const rows = orderItems.map(({ product, quantity, unitPrice }) => {
        const values = {
          order_id: orderId,
          created_at: createdAt,
          status: 'pending',
          product_id: product.id,
          product_name: product.name,
          quantity,
          unit_price_tnd: unitPrice,
          total_price_tnd: orderTotal,
          email,
          first_name: firstName,
          last_name: lastName,
          phone_number: phoneNumber,
          delivery_address: deliveryAddress,
          request_id: requestId,
          payment_method: paymentMethod,
          payment_status: 'due_on_delivery',
          subtotal_tnd: subtotal,
          discount_tnd: discount,
          delivery_fee_tnd: deliveryFee
        };
        return headers.map(header => safeCell(values[header] == null ? '' : values[header]));
      });
      sheet.getRange(sheet.getLastRow() + 1, 1, rows.length, headers.length).setValues(rows);
      return jsonOutput({ success: true, order_id: orderId });
    } finally {
      lock.releaseLock();
    }
  } catch (error) {
    return jsonOutput({ success: false, error: error.message || String(error) });
  }
}

function getOrderStatus(parameters) {
  try {
    const contact = clean(parameters.contact);
    const email = contact.toLowerCase();
    const isEmail = /^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email);
    const digits = contact.replace(/\D/g, '');
    if (!isEmail && (!/^[+0-9(). -]{7,32}$/.test(contact) || digits.length < 7 || digits.length > 15)) {
      throw new Error('Saisissez une adresse e-mail ou un numéro de téléphone valide.');
    }
    const phone = isEmail ? '' : normalizePhone(contact);

    const sheet = SpreadsheetApp.openById(SPREADSHEET_ID).getSheetByName(ORDER_SHEET_NAME);
    if (!sheet || sheet.getLastRow() < 2) throw new Error('Aucune commande trouvée pour ces coordonnées.');
    const rows = sheet.getDataRange().getDisplayValues();
    const headers = rows.shift().map(header => String(header).trim());
    const indexes = Object.fromEntries(headers.map((header, index) => [header, index]));
    for (const field of ['order_id', 'email', 'phone_number', 'status', 'product_name', 'quantity', 'total_price_tnd', 'created_at']) {
      if (indexes[field] === undefined) throw new Error(`Order Table is missing ${field}.`);
    }

    const matched = rows.filter(row => isEmail
      ? row[indexes.email].trim().toLowerCase() === email
      : normalizePhone(row[indexes.phone_number]) === phone
    );
    const grouped = {};
    matched.forEach(row => {
      const orderId = row[indexes.order_id].trim();
      if (!orderId) return;
      if (!grouped[orderId]) {
        grouped[orderId] = {
          status: row[indexes.status] || 'pending',
          created_at: row[indexes.created_at],
          total_price_tnd: row[indexes.total_price_tnd],
          items: []
        };
      }
      grouped[orderId].status = row[indexes.status] || grouped[orderId].status;
      grouped[orderId].items.push({
        name: row[indexes.product_name],
        quantity: row[indexes.quantity]
      });
    });
    const orders = Object.keys(grouped).reverse().slice(0, 10).map(orderId => grouped[orderId]);
    if (!orders.length) throw new Error('Aucune commande trouvée pour ces coordonnées.');
    return jsonOutput({
      success: true,
      orders
    });
  } catch (error) {
    return jsonOutput({ success: false, error: error.message || String(error) });
  }
}

function createReview(parameters) {
  try {
    const orderId = clean(parameters.order_id);
    const productId = clean(parameters.product_id);
    const email = clean(parameters.email).toLowerCase();
    const rating = Number(parameters.rating);
    const comment = clean(parameters.comment);
    if (!orderId || !productId || !email || !Number.isInteger(rating) || rating < 1 || rating > 5) {
      throw new Error('A valid order, product, email, and rating from 1 to 5 are required.');
    }
    if (comment.length > 1000) throw new Error('Review text must be 1000 characters or fewer.');

    const ss = SpreadsheetApp.openById(SPREADSHEET_ID);
    const orderSheet = ss.getSheetByName(ORDER_SHEET_NAME);
    if (!orderSheet || orderSheet.getLastRow() < 2) throw new Error('Order was not found.');
    const orderRows = orderSheet.getDataRange().getDisplayValues();
    const orderHeaders = orderRows.shift().map(header => String(header).trim());
    const orderIndexes = Object.fromEntries(orderHeaders.map((header, index) => [header, index]));
    for (const field of ['order_id', 'product_id', 'email']) {
      if (orderIndexes[field] === undefined) throw new Error(`Order Table is missing ${field}.`);
    }
    const verified = orderRows.some(row =>
      row[orderIndexes.order_id] === orderId &&
      row[orderIndexes.product_id] === productId &&
      row[orderIndexes.email].trim().toLowerCase() === email
    );
    if (!verified) throw new Error('Only the customer who placed this product order can review it.');

    const lock = LockService.getScriptLock();
    lock.waitLock(10000);
    try {
      let sheet = ss.getSheetByName(REVIEW_SHEET_NAME);
      if (!sheet) {
        sheet = ss.insertSheet(REVIEW_SHEET_NAME);
        sheet.appendRow(REVIEW_HEADERS);
      }
      const data = sheet.getDataRange().getDisplayValues();
      const headers = data.shift().map(header => String(header).trim());
      const indexes = Object.fromEntries(headers.map((header, index) => [header, index]));
      const missing = REVIEW_HEADERS.filter(header => indexes[header] === undefined);
      if (missing.length) {
        sheet.getRange(1, headers.length + 1, 1, missing.length).setValues([missing]);
        headers.push(...missing);
        missing.forEach((header, index) => { indexes[header] = headers.length - missing.length + index; });
      }
      const existing = data.findIndex(row =>
        row[indexes.order_id] === orderId && row[indexes.product_id] === productId
      );
      const values = {
        product_id: productId,
        order_id: orderId,
        rating,
        comment: safeCell(comment),
        created_at: new Date()
      };
      const row = headers.map(header => values[header] == null ? '' : values[header]);
      if (existing >= 0) sheet.getRange(existing + 2, 1, 1, row.length).setValues([row]);
      else sheet.appendRow(row);
    } finally {
      lock.releaseLock();
    }
    return jsonOutput({ success: true });
  } catch (error) {
    return jsonOutput({ success: false, error: error.message || String(error) });
  }
}

function getReviewsByProduct(spreadsheet) {
  const sheet = spreadsheet.getSheetByName(REVIEW_SHEET_NAME);
  if (!sheet || sheet.getLastRow() < 2) return {};
  const rows = sheet.getDataRange().getDisplayValues();
  const headers = rows.shift().map(header => String(header).trim());
  const indexes = Object.fromEntries(headers.map((header, index) => [header, index]));
  if (['product_id', 'rating', 'comment', 'created_at'].some(field => indexes[field] === undefined)) return {};
  const result = {};
  rows.forEach(row => {
    const productId = row[indexes.product_id];
    const rating = Number(row[indexes.rating]);
    if (!productId || !Number.isInteger(rating) || rating < 1 || rating > 5) return;
    if (!result[productId]) result[productId] = [];
    result[productId].push({
      rating,
      comment: row[indexes.comment],
      created_at: row[indexes.created_at],
      order_id: indexes.order_id === undefined ? '' : row[indexes.order_id]
    });
  });
  Object.values(result).forEach(reviews => reviews.reverse());
  return result;
}

function findProduct(spreadsheet, productId) {
  const sheet = spreadsheet.getSheetByName(PRODUCT_SHEET_NAME);
  if (!sheet) throw new Error(`Sheet "${PRODUCT_SHEET_NAME}" was not found.`);
  const rows = sheet.getDataRange().getValues();
  const headers = (rows.shift() || []).map(header => String(header).trim());
  const indexes = Object.fromEntries(headers.map((header, index) => [header, index]));
  for (const field of ['id', 'name', 'price_tnd', 'availability']) {
    if (indexes[field] === undefined) throw new Error(`Missing product column: ${field}`);
  }
  const row = rows.find(candidate => String(candidate[indexes.id]).trim() === productId);
  if (!row) return null;
  return {
    id: row[indexes.id],
    name: row[indexes.name],
    price_tnd: row[indexes.price_tnd],
    availability: row[indexes.availability]
  };
}

function ensureOrderHeaders(sheet) {
  let headers = sheet.getRange(1, 1, 1, sheet.getLastColumn()).getValues()[0]
    .map(header => String(header).trim());
  const missing = ORDER_HEADERS.filter(header => !headers.includes(header));
  if (missing.length) {
    sheet.getRange(1, headers.length + 1, 1, missing.length).setValues([missing]);
    headers = headers.concat(missing);
  }
}

function isUnavailable(value) {
  return ['unavailable', 'not available', 'out of stock', 'sold out', 'rupture', 'rupture de stock', '0', 'false', 'no']
    .includes(String(value).trim().toLowerCase());
}

function clean(value) {
  return String(value == null ? '' : value).trim();
}

function normalizePhone(value) {
  const digits = clean(value).replace(/\D/g, '');
  return digits.startsWith('216') && digits.length === 11 ? digits.slice(3) : digits;
}

function roundMoney(value) {
  return Math.round((value + Number.EPSILON) * 100) / 100;
}

function safeCell(value) {
  return typeof value === 'string' && /^[=+\-@]/.test(value) ? `'${value}` : value;
}

function jsonOutput(value) {
  return ContentService.createTextOutput(JSON.stringify(value))
    .setMimeType(ContentService.MimeType.JSON);
}
