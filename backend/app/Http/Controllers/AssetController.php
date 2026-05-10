<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Routing\Controller;

class AssetController extends Controller
{
    public function index()
    {
        $assets = DB::table('kln_assets')->select('*')->get();
        return response()->json($assets);
    }

    // Show single asset by ID
    public function show($id)
    {
        $asset = DB::table('kln_assets')
            ->where('assetid', $id)
            ->select([
                DB::raw('CAST(assetid AS UNSIGNED) as assetid'),
                'asset_name', 'editors', 'Kirtan_name', 'asset_type', 'locations', 'Artist', 'Asset_status', 'priority', 'published_platform', 'date', 'QC_status', 'remarks', 'kirtan_code', 'Published_status', 'Task_id', 'created_at', 'updated_at'
            ])
            ->first();
        if ($asset) {
            return response()->json(['asset' => $asset]);
        } else {
            return response()->json(['error' => 'Asset not found'], 404);
        }
    }

        // Update asset
        public function update(Request $request, $id)
        {
            $data = $request->all();
            $updateData = [
                'asset_name' => $data['asset_name'] ?? null,
                'editors' => $data['editors'] ?? null,
                'Kirtan_name' => $data['Kirtan_name'] ?? null,
                'asset_type' => $data['asset_type'] ?? null,
                'locations' => $data['locations'] ?? null,
                'Artist' => $data['Artist'] ?? null,
                'Asset_status' => $data['Asset_status'] ?? null,
                'priority' => $data['priority'] ?? null,
                'published_platform' => $data['published_platform'] ?? null,
                'date' => $data['date'] ?? null,
                'QC_status' => $data['QC_status'] ?? null,
                'remarks' => $data['remarks'] ?? null,
                'kirtan_code' => $data['kirtan_code'] ?? null,
                'Published_status' => $data['Published_status'] ?? null,
                'Task_id' => $data['Task_id'] ?? null,
                'created_at' => $data['created_at'] ?? null,
                'updated_at' => $data['updated_at'] ?? null,
            ];
            DB::table('kln_assets')->where('assetid', $id)->update($updateData);
            return response()->json(['success' => true, 'message' => 'Asset updated successfully']);
        }

        // Delete asset
        public function destroy($id)
        {
            DB::table('kln_assets')->where('assetid', $id)->delete();
            return response()->json(['success' => true, 'message' => 'Asset deleted successfully']);
        }

    public function store(Request $request)
    {
        $data = $request->all();
        // Generate assetid manually
        $maxId = DB::table('kln_assets')->max('assetid');
        $nextId = $maxId ? ($maxId + 1) : 1;
        DB::table('kln_assets')->insert([
            'assetid' => $nextId,
            'asset_name' => $data['asset_name'] ?? null,
            'editors' => $data['editors'] ?? null,
            'Kirtan_name' => $data['Kirtan_name'] ?? null,
            'asset_type' => $data['asset_type'] ?? null,
            'locations' => $data['locations'] ?? null,
            'Artist' => $data['Artist'] ?? null,
            'Asset_status' => $data['Asset_status'] ?? null,
            'priority' => $data['priority'] ?? null,
            'published_platform' => $data['published_platform'] ?? null,
        ]);
        $asset = DB::table('kln_assets')
            ->where('assetid', $nextId)
            ->select([
                DB::raw('CAST(assetid AS UNSIGNED) as assetid'),
                'asset_name', 'editors', 'Kirtan_name', 'asset_type', 'locations', 'Artist', 'Asset_status', 'priority', 'published_platform'
            ])
            ->first();
        return response()->json(['success' => true, 'asset' => $asset], 201);
    }
}
