<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

class CreateTeamsTable extends Migration
{
    public function up()
    {
        Schema::create('teams', function (Blueprint $table) {
            $table->bigInteger('team_id');
            $table->string('team_name')->nullable();
            $table->string('team_description')->nullable();
            $table->string('team_role')->nullable();
            $table->string('team_remarks')->nullable();
            $table->bigInteger('team_member_id');
            $table->string('team_member')->nullable();
            $table->timestamp('created_at')->nullable();
            $table->timestamp('updated_at')->nullable();
            $table->primary(['team_id', 'team_member_id']);
        });
    }

    public function down()
    {
        Schema::dropIfExists('teams');
    }
}
