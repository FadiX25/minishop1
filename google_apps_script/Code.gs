function doGet() {
  const productFields = [
    'id',
    'name',
    'description',
    'price_tnd',
    'category',
    'image_url',
    'sku',
    'brand',
    'availability',
    'source_url'
  ];
  const ss = SpreadsheetApp.openById(
    '1E7mFR9Xv-fSp5xJ8XO3K7RZhW397uK8KGhg93Fmqcuw'
  );
  const sheet = ss.getSheetByName('Article Table ');
  if (!sheet) {
    throw new Error('Sheet "Article Table " was not found.');
  }

  const rows = sheet.getDataRange().getValues();
  const headers = rows.shift();
  const headerIndexes = Object.fromEntries(
    headers.map((header, index) => [String(header).trim(), index])
  );
  const missingFields = productFields.filter(
    field => headerIndexes[field] === undefined
  );
  if (missingFields.length > 0) {
    throw new Error(`Missing product columns: ${missingFields.join(', ')}`);
  }
  const idIndex = headerIndexes.id;

  const products = rows
    .filter(row => row[idIndex] !== '' && row[idIndex] != null)
    .map(row =>
      Object.fromEntries(
        productFields.map(field => [
          field,
          row[headerIndexes[field]] == null ? '' : row[headerIndexes[field]]
        ])
      )
    );

  return ContentService
    .createTextOutput(JSON.stringify(products))
    .setMimeType(ContentService.MimeType.JSON);
}

function doPost(e) {
  try {
    const customerFields = [
      'email',
      'first_name',
      'last_name',
      'phone_number',
      'delivery_address'
    ];
    const parameters = e && e.parameter ? e.parameter : {};
    const missingFields = customerFields.filter(
      field => !String(parameters[field] || '').trim()
    );
    if (missingFields.length > 0) {
      throw new Error(`Missing customer fields: ${missingFields.join(', ')}`);
    }

    const email = String(parameters.email).trim();
    if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) {
      throw new Error('A valid email address is required.');
    }

    const spreadsheet = SpreadsheetApp.openById(
      '1E7mFR9Xv-fSp5xJ8XO3K7RZhW397uK8KGhg93Fmqcuw'
    );
    const userSheets = spreadsheet.getSheets().filter(
      candidate =>
        candidate
          .getName()
          .trim()
          .replace(/\s+/g, ' ')
          .toLowerCase() === 'user table'
    );
    if (userSheets.length !== 1) {
      const error = userSheets.length === 0
        ? 'Sheet "User Table" was not found.'
        : 'More than one sheet matches "User Table".';
      throw new Error(error);
    }
    const sheet = userSheets[0];

    const lastColumn = sheet.getLastColumn();
    if (lastColumn === 0) {
      throw new Error('The "User Table" sheet must contain a header row.');
    }
    const headers = sheet
      .getRange(1, 1, 1, lastColumn)
      .getValues()[0]
      .map(header => String(header).trim());
    const missingHeaders = customerFields.filter(
      field => !headers.includes(field)
    );
    if (missingHeaders.length > 0) {
      throw new Error(`Missing customer columns: ${missingHeaders.join(', ')}`);
    }

    const values = {
      email,
      first_name: String(parameters.first_name).trim(),
      last_name: String(parameters.last_name).trim(),
      phone_number: String(parameters.phone_number).trim(),
      delivery_address: String(parameters.delivery_address).trim()
    };
    const row = headers.map(field => {
      const value = values[field] || '';
      return /^[=+\-@]/.test(value) ? `'${value}` : value;
    });
    sheet.appendRow(row);

    return ContentService
      .createTextOutput(JSON.stringify({ success: true }))
      .setMimeType(ContentService.MimeType.JSON);
  } catch (error) {
    return ContentService
      .createTextOutput(
        JSON.stringify({ success: false, error: error.message || String(error) })
      )
      .setMimeType(ContentService.MimeType.JSON);
  }
}
