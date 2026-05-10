@extends('layouts.admin')
@section('content')
<div class="container">
    <h1>Add Data Source</h1>
    <form action="{{ route('data-sources.store') }}" method="POST">
        @csrf
        <div class="mb-3">
            <label for="data_link" class="form-label">Data Link (URL)</label>
            <input type="text" class="form-control" id="data_link" name="data_link" required>
        </div>
        <div class="mb-3">
            <label for="data_sourcetype" class="form-label">Source Type</label>
            <input type="text" class="form-control" id="data_sourcetype" name="data_sourcetype" required>
        </div>
        <button type="submit" class="btn btn-primary">Add Source</button>
        <a href="{{ route('data-sources.index') }}" class="btn btn-secondary">Cancel</a>
    </form>
</div>
@endsection
