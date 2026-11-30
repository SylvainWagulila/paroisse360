<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Complete the users table with the fields documented in database.md.
     */
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->string('name', 150)->change();
            $table->string('email', 190)->nullable()->change();
            $table->string('username', 80)->nullable()->unique()->after('name');
            $table->string('phone', 30)->nullable()->after('email');
            $table->boolean('is_active')->default(true)->index()->after('password');
            $table->dateTime('last_login_at')->nullable()->after('is_active');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->dropColumn(['username', 'phone', 'is_active', 'last_login_at']);
            $table->string('name', 255)->change();
            $table->string('email', 255)->nullable(false)->change();
        });
    }
};
