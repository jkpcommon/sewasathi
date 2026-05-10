<?php

namespace App\Http\Controllers;

use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Routing\Controller;
use Illuminate\Support\Str;
use Illuminate\Support\Facades\Validator;

class UserController extends Controller
{
    // Login method for authentication
    public function login(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'username' => 'required|string',
            'password' => 'required|string',
        ]);

        if ($validator->fails()) {
            return response()->json(['success' => false, 'message' => 'Invalid credentials'], 422);
        }

        $user = User::where('username', $request->username)->first();
        if (!$user || !Hash::check($request->password, $user->password)) {
            return response()->json(['success' => false, 'message' => 'Invalid username or password'], 401);
        }

        $plainTextToken = Str::random(60);
        $user->forceFill([
            'api_token' => hash('sha256', $plainTextToken),
        ])->save();

        // Return user info plus bearer token for protected API routes.
        return response()->json([
            'success' => true,
            'token' => $plainTextToken,
            'user' => [
                'userid' => $user->userid,
                'username' => $user->username,
                'role' => $user->role,
                'auth_level' => $user->auth_level,
            ]
        ]);
    }

    public function logout(Request $request)
    {
        $user = $request->user();

        if ($user) {
            $user->forceFill(['api_token' => null])->save();
        }

        return response()->json([
            'success' => true,
            'message' => 'Logged out successfully',
        ]);
    }

    public function updateFcmToken(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'fcm_token' => 'required|string',
        ]);

        if ($validator->fails()) {
            return response()->json(['success' => false, 'message' => 'FCM token is required'], 422);
        }

        $user = $request->user();
        if (!$user) {
            return response()->json(['success' => false, 'message' => 'Unauthorized'], 401);
        }

        $user->fcm_token = $request->fcm_token;
        $user->save();

        return response()->json([
            'success' => true,
            'message' => 'FCM token updated successfully',
        ]);
    }

    public function updateTimezone(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'timezone' => 'required|string|timezone',
        ]);

        if ($validator->fails()) {
            return response()->json(['success' => false, 'message' => 'Invalid timezone'], 422);
        }

        $user = $request->user();
        if (!$user) {
            // Fallback: use username from query/body if no authenticated user
            $username = $request->input('username');
            if (!$username) {
                return response()->json(['success' => false, 'message' => 'Unauthorized'], 401);
            }
            
            $user = User::where('username', $username)->first();
            if (!$user) {
                return response()->json(['success' => false, 'message' => 'User not found'], 404);
            }
        }

        $user->timezone = $request->timezone;
        $user->save();

        return response()->json([
            'success' => true,
            'message' => 'Timezone updated successfully',
            'timezone' => $user->timezone,
        ]);
    }

    public function update(Request $request, $id)
    {
        // 1. Check if user exists
        $userExists = DB::table('users')->where('userid', $id)->exists();
        if (!$userExists) {
            return response()->json(['success' => false, 'message' => 'User not found'], 404);
        }

        // 2. Validate incoming data (Crucial to prevent DB crashes)
        $validator = Validator::make($request->all(), [
            'username'   => 'sometimes|string|max:100|unique:users,username,' . $id . ',userid',
            'email'      => 'sometimes|email|max:255|unique:users,email,' . $id . ',userid',
            'auth_level' => 'sometimes|integer',
            'password'   => 'sometimes|min:6',
        ]);

        if ($validator->fails()) {
            return response()->json(['success' => false, 'errors' => $validator->errors()], 422);
        }

        try {
            // 3. Only grab what is actually in the request
            $inputs = $request->only([
                'username', 'email', 'role', 'team', 'remark', 'device', 'phone', 'auth_level'
            ]);

            // 4. Filter out null values so we don't overwrite existing data with nothing
            $updateData = array_filter($inputs, fn($value) => !is_null($value));

            if ($request->filled('password')) {
                $updateData['password'] = Hash::make($request->password);
            }

            // Use the correct timestamp column (Verify if it's updated_at or updatedAt)
            $updateData['updated_at'] = now(); 

            DB::table('users')->where('userid', $id)->update($updateData);

            return response()->json([
                'success' => true, 
                'message' => 'User updated successfully'
            ]);

        } catch (\Exception $e) {
            return response()->json([
                'success' => false, 
                'message' => 'DB Error: ' . $e->getMessage()
            ], 500);
        }
    }
    // Get list of all usernames for login dropdown
    public function getAllUsernames()
    {
        $users = DB::table('users')
            ->select(['userid', 'username', 'role'])
            ->orderBy('username', 'asc')
            ->get();

        return response()->json([
            'success' => true,
            'users' => $users
        ]);
    }

    public function index()
    {
        $users = DB::table('users')
            ->select([
                DB::raw('CAST(userid AS UNSIGNED) as userid'),
                'username', 
                'email', 
                'role', 
                'team', 
                'remark', 
                'device', 
                'auth_level', 
                'phone', 
                'createdAt' // FIXED: Removed trailing space and matched DB screenshot
            ])
            ->get();

        return response()->json($users);
    }

    public function store(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'userid'   => 'nullable|integer|unique:users,userid', 
            'username' => 'required|string|max:100|unique:users,username',
            'email'    => 'required|email|max:255|unique:users,email',
            'password' => 'required|string|min:6',
            'role'     => 'required|string|max:100',
            'auth_level'=> 'required|integer',
        ]);

        if ($validator->fails()) {
            return response()->json(['success' => false, 'errors' => $validator->errors()], 422);
        }

        try {
            $insertData = [
                'username'   => $request->username,
                'email'      => $request->email,
                'role'       => $request->role,
                'team'       => $request->team,
                'remark'     => $request->remark,
                'device'     => $request->device,
                'auth_level' => $request->auth_level,
                'password'   => Hash::make($request->password),
                'phone'      => $request->phone,
                'createdAt'  => now(), // FIXED: Matched your DB column name 'createdAt'
                'updated_at' => now(),
            ];

            if($request->has('userid')) { $insertData['userid'] = $request->userid; }

            DB::table('users')->insert($insertData);

            return response()->json(['success' => true, 'message' => 'User created successfully'], 201);

        } catch (\Exception $e) {
            return response()->json(['success' => false, 'message' => 'DB Error: ' . $e->getMessage()], 500);
        }
    }

    // update() and destroy() remain the same as they use 'userid' correctly
}