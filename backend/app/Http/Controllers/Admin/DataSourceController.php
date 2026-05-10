    // API: List all data sources as JSON
    public function apiIndex() {
        return \App\Models\DataSource::all();
    }

    // API: Store new data source from JSON
    public function apiStore(\Illuminate\Http\Request $request) {
        $validated = $request->validate([
            'data_link' => 'required|string|max:255',
            'data_text' => 'required|string',
            'data_sourcetype' => 'required|string|max:45',
        ]);
        $ds = \App\Models\DataSource::create($validated);
        return response()->json($ds, 201);
    }

    // API: Update data source from JSON
    public function apiUpdate(\Illuminate\Http\Request $request, $id) {
        $ds = \App\Models\DataSource::findOrFail($id);
        $ds->update($request->all());
        return response()->json($ds);
    }

    // API: Delete data source
    public function apiDestroy($id) {
        \App\Models\DataSource::destroy($id);
        return response()->json(['success' => true]);
    }

    // API: Search data sources for RAG context
    public function apiSearch(\Illuminate\Http\Request $request) {
        $q = $request->input('q');
        $results = \App\Models\DataSource::where('data_text', 'like', "%$q%")
            ->orWhere('data_link', 'like', "%$q%")
            ->orWhere('data_sourcetype', 'like', "%$q%")
            ->get();
        return response()->json($results);
    }
<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use App\Models\DataSource;

class DataSourceController extends Controller
{
    public function index()
    {
        $sources = DataSource::all();
        return view('admin.data_sources.index', compact('sources'));
    }

    public function create()
    {
        return view('admin.data_sources.create');
    }

    public function store(Request $request)
    {
        $request->validate([
            'data_link' => 'required|string|max:255',
            'data_sourcetype' => 'required|string|max:45',
        ]);
        $source = new DataSource();
        $source->data_link = $request->data_link;
        $source->data_sourcetype = $request->data_sourcetype;
        $source->save();
        return redirect()->route('data-sources.index')->with('success', 'Data source added!');
    }

    public function edit($id)
    {
        $source = DataSource::findOrFail($id);
        return view('admin.data_sources.edit', compact('source'));
    }

    public function update(Request $request, $id)
    {
        $request->validate([
            'data_link' => 'required|string|max:255',
            'data_sourcetype' => 'required|string|max:45',
        ]);
        $source = DataSource::findOrFail($id);
        $source->data_link = $request->data_link;
        $source->data_sourcetype = $request->data_sourcetype;
        $source->save();
        return redirect()->route('data-sources.index')->with('success', 'Data source updated!');
    }

    public function destroy($id)
    {
        $source = DataSource::findOrFail($id);
        $source->delete();
        return redirect()->route('data-sources.index')->with('success', 'Data source deleted!');
    }

    public function extract($id)
    {
        // Extraction logic will go here
        // For now, just a placeholder
        return back()->with('info', 'Extraction not implemented yet.');
    }
}
