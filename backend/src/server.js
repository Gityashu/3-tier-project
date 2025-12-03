const express = require('express');
const { initializeDatabase } = require('./config/database');

const app = express();

// Middleware
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// ===== ROUTES =====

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
