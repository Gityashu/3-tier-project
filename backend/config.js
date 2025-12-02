const { getSecrets } = require('./secrets-manager');

let cachedConfig = null;

/**
 * Get application configuration
 * Caches secrets after first retrieval to minimize AWS API calls
 */
async function getConfig() {
  if (cachedConfig) {
    console.log('📦 Using cached configuration');
    return cachedConfig;
  }

  const secrets = await getSecrets();

  cachedConfig = {
    // Database Configuration
    database: {
      user: secrets.db_user || 'postgres',
      password: secrets.db_password,
      host: secrets.db_host || 'localhost',
      port: secrets.db_port || 5432,
      database: secrets.db_name || 'users_db',
      max: 20, // Connection pool size
      idleTimeoutMillis: 30000,
      connectionTimeoutMillis: 2000
    },
    
    // Application Configuration
    app: {
      port: process.env.PORT || 5050,
      env: process.env.NODE_ENV || 'development',
      logLevel: process.env.LOG_LEVEL || 'info'
    },
    
    // AWS Configuration
    aws: {
      region: process.env.AWS_REGION || 'us-east-1',
      secretName: process.env.SECRET_NAME || '3-tier-app/database'
    }
  };

  console.log(' Configuration loaded successfully');
  return cachedConfig;
}

/**
 * Validate required configuration
 */
async function validateConfig() {
  const config = await getConfig();
  
  const required = ['database.user', 'database.password', 'database.host'];
  const missing = [];

  for (const field of required) {
    const [section, key] = field.split('.');
    if (!config[section][key]) {
      missing.push(field);
    }
  }

  if (missing.length > 0) {
    throw new Error(`Missing required configuration: ${missing.join(', ')}`);
  }

  console.log('✅ Configuration validation passed');
  return true;
}

module.exports = { getConfig, validateConfig };