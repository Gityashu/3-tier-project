const express = require('express');
const { Pool } = require('pg');
const cors = require('cors');
require('dotenv').config();

const { getConfig, validateConfig } = require('./config');

const app = express();
app.use(cors());
app.use(express.json());

let pool;

/**
 * Initialize database connection
 */
async function initializeDatabase() {
  try {
    // Validate configuration before creating pool
    await validateConfig();
    
    // Get configuration (which includes secrets)
    const config = await getConfig();
    
    console.log(`🔌 Connecting to PostgreSQL at ${config.database.host}:${config.database.port}`);
    console.log(`📚 Database: ${config.database.database}`);
    
    // Create connection pool
    pool = new Pool(config.database);
    
    // Test connection
    const client = await pool.connect();
    console.log('✅ Database connection successful');
    client.release();
    
    return true;
  } catch (error) {
    console.error('❌ Database initialization failed:', error.message);
    throw error;
  }
}

/**
 * Health check endpoint (for Kubernetes probes)
 */
app.get('/health', async (req, res) => {
  try {
    // Check if pool exists and is working
    if (!pool) {
      return res.status(503).json({ 
        status: 'unhealthy',
        reason: 'database_not_initialized'
      });
    }

    const result = await pool.query('SELECT NOW()');
    
    res.status(200).json({
      status: 'healthy',
      timestamp: new Date(),
      database: 'connected',
      uptime: process.uptime()
    });
  } catch (error) {
    console.error('Health check failed:', error);
    res.status(503).json({
      status: 'unhealthy',
      reason: error.message
    });
  }
});

/**
 * Get all users
 */
app.get('/api/users', async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT id, name, email, created_at FROM users ORDER BY id DESC'
    );
    res.json(result.rows);
  } catch (error) {
    console.error('Error fetching users:', error);
    res.status(500).json({ error: 'Failed to fetch users' });
  }
});

/**
 * Create new user
 */
app.post('/api/users', async (req, res) => {
  const { name, email } = req.body;
  
  // Validation
  if (!name || !email) {
    return res.status(400).json({ 
      error: 'Name and email are required' 
    });
  }

  if (!email.includes('@')) {
    return res.status(400).json({ 
      error: 'Invalid email format' 
    });
  }

  try {
    const result = await pool.query(
      'INSERT INTO users (name, email) VALUES ($1, $2) RETURNING id, name, email, created_at',
      [name, email]
    );
    res.status(201).json(result.rows[0]);
  } catch (error) {
    if (error.code === '23505') { // Unique violation
      return res.status(409).json({ 
        error: 'Email already exists' 
      });
    }
    console.error('Error creating user:', error);
    res.status(500).json({ error: 'Failed to create user' });
  }
});

/**
 * Delete user
 */
app.delete('/api/users/:id', async (req, res) => {
  const { id } = req.params;
  
  if (!Number.isInteger(parseInt(id))) {
    return res.status(400).json({ 
      error: 'Invalid user ID' 
    });
  }

  try {
    const result = await pool.query(
      'DELETE FROM users WHERE id = $1 RETURNING id, name, email',
      [id]
    );

    if (result.rows.length === 0) {
      return res.status(404).json({ 
        error: 'User not found' 
      });
    }

    res.json({ 
      message: 'User deleted successfully',
      user: result.rows[0]
    });
  } catch (error) {
    console.error('Error deleting user:', error);
    res.status(500).json({ error: 'Failed to delete user' });
  }
});

/**
 * Start server
 */
async function startServer() {
  try {
    console.log('🚀 Starting 3-tier backend server...');
    console.log(`📍 Environment: ${process.env.NODE_ENV || 'development'}`);

    // Initialize database
    await initializeDatabase();

    // Get configuration to know the port
    const config = await getConfig();
    const PORT = config.app.port;

    // Start listening
    app.listen(PORT, () => {
      console.log(`✅ Server running on port ${PORT}`);
      console.log(`🔗 Health check: http://localhost:${PORT}/health`);
      console.log(`🔗 API users: http://localhost:${PORT}/api/users`);
    });
  } catch (error) {
    console.error('❌ Failed to start server:', error);
    process.exit(1);
  }
}

// Handle graceful shutdown
process.on('SIGTERM', async () => {
  console.log('📴 SIGTERM signal received: closing HTTP server');
  if (pool) {
    await pool.end();
    console.log('✅ Database pool closed');
  }
  process.exit(0);
});

process.on('SIGINT', async () => {
  console.log('📴 SIGINT signal received: closing HTTP server');
  if (pool) {
    await pool.end();
    console.log('✅ Database pool closed');
  }
  process.exit(0);
});

// Start the server
startServer();
