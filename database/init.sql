-- Create database
CREATE DATABASE users_db;

-- Connect to database
\c users_db;

-- Create users table (SCHEMA ONLY - NO CREDENTIALS HERE)
CREATE TABLE users (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Create indexes for performance
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_created_at ON users(created_at DESC);

-- Insert sample data
INSERT INTO users (name, email) VALUES
('John Doe', 'john@example.com'),
('Jane Smith', 'jane@example.com'),
('Bob Johnson', 'bob@example.com');

-- ✅ NOTE: Database user and password are NOT in this file
-- ✅ They are managed separately by:
--    - Local: .env file (gitignored)
--    - Production: AWS Secrets Manager