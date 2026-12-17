const SPREADSHEET_ID = '1E7mFR9Xv-fSp5xJ8XO3K7RZhW397uK8KGhg93Fmqcuw';
const PRODUCT_SHEET_NAME = 'Article Table ';
const ORDER_SHEET_NAME = 'Order Table';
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
  'payment_status'
];

function doGet() {
  const productFields = [
    'id', 'name', 'description', 'price_tnd', 'category', 'image_url',
    'sku', 'brand', 'availability', 'source_url'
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

  const products = rows
    .filter(row => row[headerIndexes.id] !== '' && row[headerIndexes.id] != null)
    .map(row => Object.fromEntries(productFields.map(field => [
      field,
      row[headerIndexes[field]] == null ? '' : row[headerIndexes[field]]
    ])));
  return jsonOutput(products);
}

function doPost(e) {
  try {
    const parameters = e && e.parameter ? e.parameter : {};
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
    if (clean(parameters.payment_method) !== 'cash_on_delivery') throw new Error('Only cash on delivery is supported.');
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
    const orderTotal = Math.round(orderItems.reduce(
      (sum, item) => sum + item.unitPrice * item.quantity, 0
    ) * 100) / 100;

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
          payment_method: 'cash_on_delivery',
          payment_status: 'due_on_delivery'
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

function safeCell(value) {
  return typeof value === 'string' && /^[=+\-@]/.test(value) ? `'${value}` : value;
}

function jsonOutput(value) {
  return ContentService.createTextOutput(JSON.stringify(value))
    .setMimeType(ContentService.MimeType.JSON);
}
