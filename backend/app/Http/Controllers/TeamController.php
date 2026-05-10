<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Routing\Controller;

class TeamController extends Controller
{
    public function index()
    {
        $query = DB::table('teams')
            ->select([
                DB::raw('CAST(team_id AS UNSIGNED) as team_id'),
                'team_name', 'team_description', 'team_role', 'team_remarks', 
                'team_member_id', 'team_member', 'created_at', 'updated_at'
            ]);
        
        if (request()->has('team_id')) {
            $query->where('team_id', request('team_id'));
        }
        
        return response()->json($query->get());
    }

    public function store(Request $request)
    {
        $data = $request->all();
        
        // Calculate the ID for the NEW team once
        $maxId = DB::table('teams')->max('team_id');
        $nextId = $maxId ? ($maxId + 1) : 1;

        // Normalize members list (handle both single object and list of objects)
        $members = $data['team_members'] ?? [];
        if (empty($members) && !empty($data['team_member'])) {
            $members = [['team_member' => $data['team_member']]];
        }

        if (empty($members)) {
            return response()->json(['success' => false, 'message' => 'No team members provided'], 400);
        }

        try {
            DB::beginTransaction();
            $insertedCount = 0;

            foreach ($members as $member) {
                $username = $member['team_member'] ?? null;
                
                if (!$username) continue;

                // Lookup user ID strictly using 'userid' from your users table schema
                $user = DB::table('users')->where('username', $username)->first();
                $userId = $user ? $user->userid : null;

                if ($userId) {
                    DB::table('teams')->insert([
                        'team_id'          => $nextId, // Shared ID for the whole team
                        'team_name'        => $data['team_name'] ?? null,
                        'team_description' => $data['team_description'] ?? null,
                        'team_role'        => $member['team_role'] ?? ($data['team_role'] ?? null),
                        'team_remarks'     => $data['team_remarks'] ?? null,
                        'team_member_id'   => $userId,
                        'team_member'      => $username,
                        'created_at'       => now(),
                        'updated_at'       => now(),
                    ]);
                    $insertedCount++;
                }
            }

            if ($insertedCount > 0) {
                DB::commit();
                return response()->json(['success' => true, 'message' => 'Team created with ' . $insertedCount . ' members'], 201);
            }

            DB::rollBack();
            return response()->json(['success' => false, 'message' => 'Could not find valid user IDs for the provided members'], 400);

        } catch (\Exception $e) {
            DB::rollBack();
            return response()->json(['success' => false, 'message' => 'Database Error: ' . $e->getMessage()], 500);
        }
    }

    public function update(Request $request, $id)
    {
        $members = $request->input('team_members', []);
        if (empty($members) || !is_array($members)) {
            return response()->json(['success' => false, 'message' => 'A team must have at least one member.'], 400);
        }

        try {
            DB::beginTransaction();

            // Delete all existing members for this team
            DB::table('teams')->where('team_id', $id)->delete();

            $insertedCount = 0;
            foreach ($members as $member) {
                $username = $member['team_member'] ?? null;
                if (!$username) continue;
                $user = DB::table('users')->where('username', $username)->first();
                $userId = $user ? $user->userid : null;
                if ($userId) {
                    DB::table('teams')->insert([
                        'team_id'          => $id,
                        'team_name'        => $request->team_name,
                        'team_description' => $request->team_description,
                        'team_role'        => $member['team_role'] ?? $request->team_role,
                        'team_remarks'     => $request->team_remarks,
                        'team_member_id'   => $userId,
                        'team_member'      => $username,
                        'created_at'       => now(),
                        'updated_at'       => now(),
                    ]);
                    $insertedCount++;
                }
            }

            if ($insertedCount > 0) {
                DB::commit();
                return response()->json(['success' => true, 'message' => 'Team updated with ' . $insertedCount . ' members']);
            }

            DB::rollBack();
            return response()->json(['success' => false, 'message' => 'Could not find valid user IDs for the provided members'], 400);

        } catch (\Exception $e) {
            DB::rollBack();
            return response()->json(['success' => false, 'message' => $e->getMessage()], 500);
        }
    }

    public function destroy($id)
    {
        DB::table('teams')->where('team_id', $id)->delete();
        return response()->json(['success' => true, 'message' => 'Team deleted successfully']);
    }

    /**
     * Update only the team_role for a specific (team_id, team_member) row.
     * Identifies the row by team_id + team_member (case-insensitive). No insert/delete.
     */
    public function updateMemberRole(Request $request, $id)
    {
        $teamMember = $request->input('team_member');
        $teamRole = $request->input('team_role');

        if (!$teamMember || $teamRole === null) {
            return response()->json([
                'success' => false,
                'message' => 'team_member and team_role are required',
            ], 400);
        }

        try {
            $affected = DB::table('teams')
                ->where('team_id', $id)
                ->whereRaw('LOWER(team_member) = ?', [strtolower($teamMember)])
                ->update([
                    'team_role' => $teamRole,
                    'updated_at' => now(),
                ]);

            if ($affected === 0) {
                return response()->json([
                    'success' => false,
                    'message' => 'No matching member row found',
                ], 404);
            }

            return response()->json([
                'success' => true,
                'message' => 'Role updated',
                'affected' => $affected,
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Database Error: ' . $e->getMessage(),
            ], 500);
        }
    }
}
