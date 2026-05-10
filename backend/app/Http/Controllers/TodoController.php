<?php

namespace App\Http\Controllers;

use App\Models\Todo;
use Illuminate\Http\Request;
use Illuminate\Http\JsonResponse;

class TodoController extends Controller
{
    /**
     * Display a listing of all todos for the logged-in user
     */
    public function index(Request $request): JsonResponse
    {
        try {
            $userId = $request->input('user_id');
            
            if (!$userId) {
                return response()->json(['message' => 'User ID required'], 400);
            }

            $todos = Todo::where('user_id', $userId)
                ->orderBy('scheduled_at', 'asc')
                ->get();

            return response()->json([
                'success' => true,
                'data' => $todos,
                'count' => $todos->count(),
            ]);
        } catch (\Exception $e) {
            return response()->json(['message' => 'Error fetching todos: ' . $e->getMessage()], 500);
        }
    }

    /**
     * Store a newly created todo
     */
    public function store(Request $request): JsonResponse
    {
        try {
            $userId = $request->input('user_id');
            
            if (!$userId) {
                return response()->json(['message' => 'User ID required'], 400);
            }

            $validated = $request->validate([
                'todo_topic' => 'nullable|string|max:65535',
                'todo_for' => 'nullable|string|max:65535',
                'scheduled_at' => 'nullable|date_format:Y-m-d H:i:s',
            ]);

            $todo = Todo::create([
                'user_id' => $userId,
                'todo_topic' => $validated['todo_topic'],
                'todo_for' => $validated['todo_for'] ?? null,
                'scheduled_at' => $validated['scheduled_at'],
                'status' => 'pending',
                'notification_sent' => false,
            ]);

            return response()->json([
                'success' => true,
                'message' => 'Todo created successfully',
                'data' => $todo,
            ], 201);
        } catch (\Illuminate\Validation\ValidationException $e) {
            return response()->json(['message' => 'Validation error', 'errors' => $e->errors()], 422);
        } catch (\Exception $e) {
            return response()->json(['message' => 'Error creating todo: ' . $e->getMessage()], 500);
        }
    }

    /**
     * Display the specified todo
     */
    public function show(Request $request, string $id): JsonResponse
    {
        try {
            $userId = $request->input('user_id');
            
            if (!$userId) {
                return response()->json(['message' => 'User ID required'], 400);
            }

            $todo = Todo::where('todo_id', $id)
                ->where('user_id', $userId)
                ->first();

            if (!$todo) {
                return response()->json(['message' => 'Todo not found'], 404);
            }

            return response()->json([
                'success' => true,
                'data' => $todo,
            ]);
        } catch (\Exception $e) {
            return response()->json(['message' => 'Error fetching todo: ' . $e->getMessage()], 500);
        }
    }

    /**
     * Update the specified todo
     */
    public function update(Request $request, string $id): JsonResponse
    {
        try {
            $userId = $request->input('user_id');
            
            if (!$userId) {
                return response()->json(['message' => 'User ID required'], 400);
            }

            $todo = Todo::where('todo_id', $id)
                ->where('user_id', $userId)
                ->first();

            if (!$todo) {
                return response()->json(['message' => 'Todo not found'], 404);
            }

            $validated = $request->validate([
                'todo_topic' => 'sometimes|required|string|max:65535',
                'todo_for' => 'nullable|string|max:65535',
                'scheduled_at' => 'sometimes|required|date_format:Y-m-d H:i:s',
                'status' => 'sometimes|in:pending,completed,cancelled',
                'notification_sent' => 'sometimes|boolean',
                'completed_at' => 'nullable|date_format:Y-m-d H:i:s',
            ]);

            $todo->update($validated);

            return response()->json([
                'success' => true,
                'message' => 'Todo updated successfully',
                'data' => $todo,
            ]);
        } catch (\Illuminate\Validation\ValidationException $e) {
            return response()->json([
                'message' => 'Validation error',
                'errors' => $e->errors(),
                'status' => 422
            ], 422);
        } catch (\Exception $e) {
            \Log::error('Todo update error: ' . $e->getMessage());
            return response()->json([
                'message' => 'Error updating todo: ' . $e->getMessage(),
                'status' => 500
            ], 500);
        }
    }

    /**
     * Remove the specified todo
     */
    public function destroy(Request $request, string $id): JsonResponse
    {
        try {
            $userId = $request->input('user_id');
            
            if (!$userId) {
                return response()->json(['message' => 'User ID required'], 400);
            }

            $todo = Todo::where('todo_id', $id)
                ->where('user_id', $userId)
                ->first();

            if (!$todo) {
                return response()->json(['message' => 'Todo not found'], 404);
            }

            $todo->delete();

            return response()->json([
                'success' => true,
                'message' => 'Todo deleted successfully',
            ]);
        } catch (\Exception $e) {
            return response()->json(['message' => 'Error deleting todo: ' . $e->getMessage()], 500);
        }
    }

    /**
     * Get todos by status
     */
    public function getByStatus(Request $request, string $status): JsonResponse
    {
        try {
            $userId = $request->input('user_id');
            
            if (!$userId) {
                return response()->json(['message' => 'User ID required'], 400);
            }

            $todos = Todo::where('user_id', $userId)
                ->where('status', $status)
                ->orderBy('scheduled_at', 'asc')
                ->get();

            return response()->json([
                'success' => true,
                'data' => $todos,
                'count' => $todos->count(),
            ]);
        } catch (\Exception $e) {
            return response()->json(['message' => 'Error fetching todos: ' . $e->getMessage()], 500);
        }
    }

    /**
     * Mark todo as completed
     */
    public function markCompleted(Request $request, string $id): JsonResponse
    {
        try {
            $userId = $request->input('user_id');
            
            if (!$userId) {
                return response()->json(['message' => 'User ID required'], 400);
            }

            $todo = Todo::where('todo_id', $id)
                ->where('user_id', $userId)
                ->first();

            if (!$todo) {
                return response()->json(['message' => 'Todo not found'], 404);
            }

            $todo->update([
                'status' => 'completed',
                'completed_at' => now(),
            ]);

            return response()->json([
                'success' => true,
                'message' => 'Todo marked as completed',
                'data' => $todo,
            ]);
        } catch (\Exception $e) {
            return response()->json(['message' => 'Error updating todo: ' . $e->getMessage()], 500);
        }
    }
}
