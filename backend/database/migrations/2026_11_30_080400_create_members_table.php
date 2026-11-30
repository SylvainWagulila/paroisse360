<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('members', function (Blueprint $table) {
            $table->id();
            $table->string('member_number', 30)->unique();
            $table->string('last_name', 100)->index();
            $table->string('post_name', 100)->nullable();
            $table->string('first_name', 100)->nullable();
            $table->string('phone', 30)->nullable()->index();
            $table->string('email', 190)->nullable();
            $table->string('gender', 20)->nullable();
            $table->date('birth_date')->nullable();
            $table->string('address', 255)->nullable();
            $table->date('registration_date')->index();
            $table->text('notes')->nullable();
            $table->string('status', 20)->default('active')->index();
            $table->dateTime('archived_at')->nullable();
            $table->foreignId('archived_by')
                ->nullable()
                ->constrained('users')
                ->nullOnDelete();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('members');
    }
};
