<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

class CreateKlnAssetsTable extends Migration
{
    public function up()
    {
        Schema::create('kln_assets', function (Blueprint $table) {
            $table->bigIncrements('assetid');
            $table->string('asset_name')->nullable();
            $table->string('editors')->nullable();
            $table->string('Kirtan_name')->nullable();
            $table->string('asset_type')->nullable();
            $table->string('locations')->nullable();
            $table->string('Artist')->nullable();
            $table->string('Asset_status')->nullable();
            $table->string('priority')->nullable();
            $table->string('published_platform')->nullable();
            $table->date('date')->nullable();
            $table->string('QC_status')->nullable();
            $table->string('remarks')->nullable();
            $table->string('kirtan_code')->nullable();
            $table->string('Published_status')->nullable();
            $table->string('Task_id')->nullable();
        });
    }

    public function down()
    {
        Schema::dropIfExists('kln_assets');
    }
}
