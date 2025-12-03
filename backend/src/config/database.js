const { Pool } = require('pg');
const { loadSecrets } = require('./secrets');

let dbPool = null;

/**
 * Initialize PostgreSQL connection pool
 * Loads secrets from environment (local) or CSI Driver (production)
 */
async function initializeDatabase() {
  // Return existing pool if already initialized
  if (dbPool) {
    return dbPool;
  }

  console.log('🔄 Initializing database connection...');

  try {
    const secrets = await loadSecrets();

    const config = {
      host: secrets.db_host,
      port: parseInt(secrets.db_port) || 5432,
      database: secrets.db_name,
      user: secrets.db_user,
      password: secrets.db_password,
      max: 10, // Max connections in pool
      idleTimeoutMillis: 30000,
      connectionTimeoutMillis: 2000,
    };

    // Add SSL for production (RDS requires SSL)
    if (process.env.NODE_ENV === 'production') {
      config.ssl = {
        rejectUnauthorized: false, // Accept self-signed cert from RDS
      };
      console.log('🔒 SSL enabled for production RDS');
    }

    // Create connection pool
    dbPool = new Pool(config);

    // Handle pool errors
    dbPool.on('error', (err) => {
      console.error('❌ Unexpected error on idle client:', err);
      process.exit(-1);
    });

    dbPool.on('connect', () => {
      console.log('✅ Database connection established');
    });

    // Test connection
    const client = await dbPool.connect();
    const result = await client.query('SELECT NOW()');
    client.release();

    console.log(`✅ Database connected successfully at ${secrets.db_host}`);
    return dbPool;
  } catch (error) {
    console.error('❌ Failed to initialize database:', error.message);
    process.exit(1);
  }
}

/**
 * Get database pool (use this to query)
 */
function getPool() {
  if (!dbPool) {
    throw new Error('Database not initialized. Call initializeDatabase() first.');
  }
  return dbPool;
}

/**
 * Close database connection
 */
async function closeDatabase() {
  if (dbPool) {
    await dbPool.end();
    console.log('✅ Database connection closed');
  }
}

module.exports = {
  initializeDatabase,
  getPool,
  closeDatabase,
};
