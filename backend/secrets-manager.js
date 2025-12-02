const AWS = require('aws-sdk');

// AWS Secrets Manager client
const secretsManager = new AWS.SecretsManager({
  region: process.env.AWS_REGION || 'us-east-1'
});

/**
 * Get secrets from AWS Secrets Manager
 * Falls back to environment variables for local development
 */
async function getSecrets() {
  // In local development, use .env file
  if (process.env.NODE_ENV !== 'production') {
    console.log('🔓 Development mode: Using .env file for secrets');
    return {
      db_host: process.env.DB_HOST,
      db_port: process.env.DB_PORT,
      db_user: process.env.DB_USER,
      db_password: process.env.DB_PASSWORD,
      db_name: process.env.DB_NAME
    };
  }

  // In production, fetch from AWS Secrets Manager
  try {
    console.log('🔐 Production mode: Fetching secrets from AWS Secrets Manager');
    
    const secretName = process.env.SECRET_NAME || '3-tier-app/database';
    
    const secretsData = await secretsManager
      .getSecretValue({ SecretId: secretName })
      .promise();

    let secrets;
    if ('SecretString' in secretsData) {
      secrets = JSON.parse(secretsData.SecretString);
    } else {
      // Binary secret - less common for this use case
      const buff = Buffer.from(secretsData.SecretBinary, 'base64');
      secrets = JSON.parse(buff.toString('ascii'));
    }

    console.log('✅ Successfully fetched secrets from AWS Secrets Manager');
    return secrets;
  } catch (error) {
    console.error('❌ Error fetching secrets from AWS Secrets Manager:', error);
    
    // Fallback to environment variables (as backup)
    console.warn('⚠️  Falling back to environment variables');
    return {
      db_host: process.env.DB_HOST,
      db_port: process.env.DB_PORT,
      db_user: process.env.DB_USER,
      db_password: process.env.DB_PASSWORD,
      db_name: process.env.DB_NAME
    };
  }
}

module.exports = { getSecrets };