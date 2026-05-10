-- Direct SQL script to update todos table fields to LONGTEXT
-- Run this if the Laravel migration fails or cannot connect to the database

ALTER TABLE todos MODIFY COLUMN todo_topic LONGTEXT NOT NULL;
ALTER TABLE todos MODIFY COLUMN todo_for LONGTEXT NULL;

-- Verify the changes
DESCRIBE todos;
