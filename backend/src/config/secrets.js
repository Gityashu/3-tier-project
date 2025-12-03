const fs = require('fs').promises;
const path = require('path');

/**
 * Load secrets from environment (local) or CSI Driver (production)
 * 
 * LOCAL DEV: Reads from .env file via process.env
 * PRODUCTION: Reads from /mnt/secrets-store/* files (CSI Driver)
 */

async function loadSecrets() {
  const env = process.env.NODE_ENV || 'development';

  console.log(`📚 Loading secrets for environment: ${env}`);

  if (env === 'development') {
    // ✅ LOCAL DEVELOPMENT: Load from .env (Docker Compose sets these)
    console.log('📄 Reading secrets from environment (.env)...');
    
    const secrets = {
      db_user: process.env.DB_USER,
      db_password: process.env.DB_PASSWORD,
      db_host: process.env.DB_HOST,
      db_name: process.env.DB_NAME,
      db_port: process.env.DB_PORT || '5432',
      jwt_secret: process.env.JWT_SECRET || 'dev-jwt-secret-insecure',
      api_key: process.env.API_KEY || 'dev-api-key',
    };

    // Validate required secrets
    if (!secrets.db_user || !secrets.db_password || !secrets.db_host) {
      throw new Error('❌ Missing required secrets in .env file');
    }

    console.log('✅ Secrets loaded from .env');
    return secrets;
  }

  // ✅ PRODUCTION: Load from Secrets Manager via CSI Driver
  console.log('🔒 Reading secrets from CSI Driver (/mnt/secrets-store)...');
  
  const secretsPath = '/mnt/secrets-store';
  const secrets = {};

  try {
    // Read each secret file
    const secretFiles = {
      db_user: 'db-user',
      db_password: 'db-password',
      db_host: 'db-host',
      db_name: 'db-name',
      db_port: 'db-port',
      jwt_secret: 'jwt-secret',
      api_key: 'api-key',
    };

    for (const [key, fileName] of Object.entries(secretFiles)) {
      const filePath = path.join(secretsPath, fileName);
      try {
        const value = await fs.readFile(filePath, 'utf8');
        secrets[key] = value.trim();
      } catch (error) {
        // Some secrets might be optional
        if (['api_key'].includes(key)) {
          console.warn(`⚠️  Optional secret not found: ${fileName}`);
        } else {
          throw new Error(`Cannot read secret from ${filePath}: ${error.message}`);
        }
      }
    }

    console.log('✅ Secrets loaded from CSI Driver');
    return secrets;
  } catch (error) {
    console.error('❌ Failed to load secrets from CSI Driver:', error.message);
    process.exit(1);
  }
}

/**
 * Validate secrets are available
 */
async function validateSecrets() {
  try {
    const secrets = await loadSecrets();
    
    if (!secrets.db_user || !secrets.db_password) {
      throw new Error('Database credentials missing');
    }

    return true;
  } catch (error) {
    console.error('❌ Secrets validation failed:', error.message);
    return false;
  }
}

module.exports = {
  loadSecrets,
  validateSecrets,
};
