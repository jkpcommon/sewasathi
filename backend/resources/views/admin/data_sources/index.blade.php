@extends('layouts.admin')
@section('content')
<div class="container">
    <h1>Data Sources</h1>
    <a href="{{ route('data-sources.create') }}" class="btn btn-primary mb-3">Add Data Source</a>
    @if(session('success'))
        <div class="alert alert-success">{{ session('success') }}</div>
    @endif
    <table class="table table-bordered">
        <thead>
            <tr>
                <th>ID</th>
                <th>Link</th>
                <th>Type</th>
                <th>Actions</th>
            </tr>
        </thead>
        <tbody>
            @foreach($sources as $source)
            <tr>
                <td>{{ $source->data_id }}</td>
                <td>{{ $source->data_link }}</td>
                <td>{{ $source->data_sourcetype }}</td>
                <td>
                    <a href="{{ route('data-sources.edit', $source->data_id) }}" class="btn btn-sm btn-warning">Edit</a>
                    <form action="{{ route('data-sources.destroy', $source->data_id) }}" method="POST" style="display:inline-block;">
                        @csrf
                        @method('DELETE')
                        <button type="submit" class="btn btn-sm btn-danger">Delete</button>
                    </form>
                    <form action="{{ route('data-sources.extract', $source->data_id) }}" method="POST" style="display:inline-block;">
                        @csrf
                        <button type="submit" class="btn btn-sm btn-info">Extract</button>
                    </form>
                </td>
            </tr>
            @endforeach
        </tbody>
    </table>
</div>
@endsection
