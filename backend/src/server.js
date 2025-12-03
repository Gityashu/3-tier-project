const express = require('express');
const cors = require('cors');  
const { initializeDatabase } = require('./config/database');

const app = express();
// CORS: allow frontend
app.use(cors({
  origin: 'http://localhost:3000',
  methods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'],
  allowedHeaders: ['Content-Type', 'Authorization', 'x-api-key'],
}));

// Middleware
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// ===== ROUTES =====



app.get('/health', (req, res) => {
  res.json({ status: 'healthy' });
});

/**
 * Health check endpoint (for K8s probes)
 */
app.get('/api/health', async (req, res) => {
  try {
    // Quick database check
    const pool = require('./config/database').getPool();
    const result = await pool.query('SELECT NOW()');
    
    res.json({
      status: 'healthy',
      timestamp: new Date().toISOString(),
      database: 'connected',
    });
  } catch (error) {
    res.status(503).json({
      status: 'unhealthy',
      database: 'disconnected',
      error: error.message,
    });
  }
});

/**
 * Ready endpoint (more thorough health check)
 */
app.get('/api/ready', async (req, res) => {
  try {
    const pool = require('./config/database').getPool();
    const result = await pool.query('SELECT COUNT(*) FROM pg_tables');
    
    res.json({
      status: 'ready',
      tables: result.rows.count,
    });
  } catch (error) {
    res.status(503).json({
      status: 'not_ready',
      error: error.message,
    });
  }
});

/**
 * Example API endpoint using database
 */
app.get('/api/users', async (req, res) => {
  try {
    const pool = require('./config/database').getPool();
    const result = await pool.query('SELECT id, username, email FROM users LIMIT 10');
    
    res.json({
      success: true,
      data: result.rows,
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      error: error.message,
    });
  }
});

app.post('/api/users', async (req, res) => {
  try {
    const { name, email } = req.body;

    if (!name || !email) {
      return res.status(400).json({
        success: false,
        error: 'Name and email are required',
      });
    }

    const pool = require('./config/database').getPool();

    const DUMMY_PASSWORD_HASH = 'demo-password-hash';

    const result = await pool.query(
      'INSERT INTO users (username, email, password_hash) VALUES ($1, $2, $3) RETURNING id, username AS name, email',
      [name, email, DUMMY_PASSWORD_HASH]
    );
    res.status(201).json({
      success: true,
      data: result.rows[0],
    });
  } catch (error) {
    console.error('Error creating user:', error);
    res.status(500).json({
      success: false,
      error: error.message,
    });
  }
});

// ===== ERROR HANDLING =====

app.use((err, req, res, next) => {
  console.error('❌ Unhandled error:', err);
  res.status(500).json({
    error: 'Internal server error',
    message: process.env.NODE_ENV === 'development' ? err.message : undefined,
  });
});

// ===== START SERVER =====

async function startServer() {
  try {
    console.log('🚀 Starting backend server...');
    console.log(`📊 Environment: ${process.env.NODE_ENV}`);

    // Initialize database connection
    console.log('🔄 Initializing database...');
    await initializeDatabase();

    const PORT = process.env.PORT || 5050;
    
    app.listen(PORT, () => {
      console.log(`✅ Server running on http://localhost:${PORT}`);
      console.log(`📝 Health check: http://localhost:${PORT}/api/health`);
      console.log(`📝 Ready check: http://localhost:${PORT}/api/ready`);
    });
  } catch (error) {
    console.error('❌ Failed to start server:', error.message);
    process.exit(1);
  }
}

// Start on module load
if (require.main === module) {
  startServer();
}

module.exports = app;
