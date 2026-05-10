<?php
/**
 * API Diagnostic Test Script
 * Upload this to /public/api_test.php and visit http://apiknmam.kripalunidhi.org/api_test.php
 * This will help diagnose what's wrong with the API
 */

header('Content-Type: application/json');

$diagnostics = [
    'timestamp' => date('Y-m-d H:i:s'),
    'server_info' => php_uname(),
    'php_version' => phpversion(),
    'laravel_status' => 'checking...',
    'database_connection' => 'checking...',
    'api_endpoints' => [],
    'errors' => [],
];

try {
    // Check if Laravel is loaded
    $laravelPath = __DIR__ . '/../vendor/autoload.php';
    if (file_exists($laravelPath)) {
        $diagnostics['laravel_status'] = 'Laravel autoloader found ✓';
    } else {
        $diagnostics['errors'][] = 'Laravel autoloader not found - run composer install';
        $diagnostics['laravel_status'] = 'MISSING';
    }

    // Try to load Laravel and check database
    if (file_exists($laravelPath)) {
        require $laravelPath;
        
        // Try to load the application
        $app = require __DIR__ . '/../bootstrap/app.php';
        
        try {
            // Test database connection
            $pdo = DB::connection()->getPdo();
            if ($pdo) {
                $diagnostics['database_connection'] = 'Connected ✓';
                
                // Test if todos table exists
                $result = DB::table('information_schema.tables')
                    ->where('table_schema', DB::getDatabaseName())
                    ->where('table_name', 'todos')
                    ->first();
                
                if ($result) {
                    $diagnostics['database_connection'] .= ' - todos table found ✓';
                } else {
                    $diagnostics['errors'][] = 'todos table not found - run migrations';
                }
            }
        } catch (\Exception $e) {
            $diagnostics['errors'][] = 'Database error: ' . $e->getMessage();
            $diagnostics['database_connection'] = 'FAILED';
        }
    }

    // Check API endpoints existence
    $endpoints = [
        '/api/todos' => 'GET (fetch todos)',
        '/api/todos' => 'POST (create todo)',
        '/api/users' => 'GET (fetch users)',
        '/api/login' => 'POST (login)',
    ];

    $diagnostics['api_endpoints'] = array_keys($endpoints);

} catch (\Exception $e) {
    $diagnostics['errors'][] = 'General error: ' . $e->getMessage();
}

// Add test data
$diagnostics['test_user_id'] = 1;
$diagnostics['test_endpoint'] = 'GET /api/todos?user_id=1';
$diagnostics['how_to_test'] = 'Try calling: curl "http://apiknmam.kripalunidhi.org/api/todos?user_id=1"';

echo json_encode($diagnostics, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES);
?>
