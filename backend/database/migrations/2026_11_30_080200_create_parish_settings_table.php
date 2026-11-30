<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('parish_settings', function (Blueprint $table) {
            $table->id();
            $table->string('parish_name', 180);
            $table->string('logo_path', 255)->nullable();
            $table->string('address', 255)->nullable();
            $table->string('phone', 30)->nullable();
            $table->string('email', 190)->nullable();
            $table->string('timezone', 64)->nullable();
            $table->foreignId('default_currency_id')
                ->nullable()
                ->constrained('currencies')
                ->restrictOnDelete();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('parish_settings');
    }
};
