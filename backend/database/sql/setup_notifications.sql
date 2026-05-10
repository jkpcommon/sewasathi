-- Create notifications_log table for fallback notification storage
CREATE TABLE IF NOT EXISTS notifications_log (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_name VARCHAR(255) NOT NULL,
    created_by_name VARCHAR(255) NOT NULL,
    task_id BIGINT UNSIGNED,
    task_name VARCHAR(255),
    type VARCHAR(50) DEFAULT 'task_created',
    title VARCHAR(255) NOT NULL,
    message LONGTEXT NOT NULL,
    is_read BOOLEAN DEFAULT FALSE,
    status ENUM('pending', 'processed', 'failed') DEFAULT 'pending',
    error_message LONGTEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    INDEX idx_user_name (user_name),
    INDEX idx_created_by_name (created_by_name),
    INDEX idx_task_id (task_id),
    INDEX idx_status (status),
    INDEX idx_created_at (created_at)
);

-- Verify notifications table structure
-- This should already exist, but we'll check it has all required fields
ALTER TABLE notifications 
    ADD COLUMN IF NOT EXISTS task_id BIGINT UNSIGNED AFTER created_by_id,
    ADD COLUMN IF NOT EXISTS type VARCHAR(50) DEFAULT 'task_created' AFTER created_by_id,
    ADD COLUMN IF NOT EXISTS title VARCHAR(255) AFTER type,
    ADD COLUMN IF NOT EXISTS message LONGTEXT AFTER title,
    ADD COLUMN IF NOT EXISTS reference_id VARCHAR(255) AFTER message,
    ADD COLUMN IF NOT EXISTS is_read BOOLEAN DEFAULT FALSE AFTER reference_id,
    ADD COLUMN IF NOT EXISTS read_at TIMESTAMP NULL AFTER is_read;

-- Create indexes for better query performance
ALTER TABLE notifications
    ADD INDEX IF NOT EXISTS idx_user_id_is_read (user_id, is_read),
    ADD INDEX IF NOT EXISTS idx_task_id (task_id),
    ADD INDEX IF NOT EXISTS idx_type (type),
    ADD INDEX IF NOT EXISTS idx_created_at (created_at);

-- Display the current notifications table structure
DESCRIBE notifications;

-- Display the notifications_log table structure
DESCRIBE notifications_log;

-- Check for any pending notifications in the log
SELECT COUNT(*) as pending_notifications FROM notifications_log WHERE status = 'pending';
