<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::create('kln_assets', function (Blueprint $table) {
            $table->integer('assetid')->primary();
            $table->string('asset_name', 255);
            $table->string('editors', 255)->nullable();
            $table->string('Kirtan_name', 255)->nullable();
            $table->string('asset_type', 100)->nullable();
            $table->string('locations', 255)->nullable();
            $table->string('Artist', 255)->nullable();
            $table->string('Asset_status', 100)->nullable();
            $table->string('priority', 50)->nullable();
            $table->string('published_platform', 100)->nullable();
            $table->date('date')->nullable();
            $table->string('QC_status', 100)->nullable();
            $table->string('remarks', 255)->nullable();
            $table->string('kirtan_code', 100)->nullable();
            $table->string('Published_status', 100)->nullable();
            $table->string('Task_id', 100)->nullable();
            $table->timestamps();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('kln_assets');
    }
};
