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
