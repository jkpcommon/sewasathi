<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

class CreateTasksTable extends Migration
{
    public function up()
    {
        Schema::create('tasks', function (Blueprint $table) {
            $table->bigIncrements('taskid');
            $table->string('user_name')->nullable();
            $table->string('role')->nullable();
            $table->string('task_name')->nullable();
            $table->string('project')->nullable();
            $table->string('asset_id')->nullable();
            $table->string('priority')->default('Medium');
            $table->date('date_start')->nullable();
            $table->date('date_end')->nullable();
            $table->string('status_progress')->default('Not Started');
            $table->string('remarks')->nullable();
            $table->string('created_by')->nullable();
            $table->string('last_update')->nullable();
            $table->double('effort_hrs')->nullable();
            $table->string('others')->nullable();
            $table->timestamp('created_at')->nullable();
            $table->timestamp('updated_at')->nullable();
        });
    }

    public function down()
    {
        Schema::dropIfExists('tasks');
    }
}
