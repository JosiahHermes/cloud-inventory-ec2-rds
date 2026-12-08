require('dotenv').config();

const fs = require('fs');
const path = require('path');
const mysql = require('mysql2/promise');

/**
 * Initialize the MySQL database and tables from sql/schema.sql.
 */
async function initDatabase() {
  const schemaPath = path.join(__dirname, '..', 'sql', 'schema.sql');
  const schemaSql = fs.readFileSync(schemaPath, 'utf8');

  const connection = await mysql.createConnection({
    host: process.env.DB_HOST,
    port: Number(process.env.DB_PORT || 3306),
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    multipleStatements: true,
  });

  try {
    await connection.query(schemaSql);
    console.log('[db:init] Database dan tabel inventory_items berhasil disiapkan.');
  } finally {
    await connection.end();
  }
}

initDatabase().catch((err) => {
  console.error('[db:init] Gagal inisialisasi database:', err.message);
  process.exit(1);
});
