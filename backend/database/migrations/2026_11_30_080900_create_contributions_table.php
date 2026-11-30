<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('contributions', function (Blueprint $table) {
            $table->id();
            $table->string('reference', 40)->unique();
            $table->foreignId('member_id')
                ->nullable()
                ->constrained('members')
                ->restrictOnDelete();
            $table->foreignId('category_id')
                ->constrained('contribution_categories')
                ->restrictOnDelete();
            $table->foreignId('event_id')
                ->nullable()
                ->constrained('events')
                ->restrictOnDelete();
            $table->foreignId('currency_id')
                ->constrained('currencies')
                ->restrictOnDelete();
            $table->decimal('amount', 15, 2);
            $table->dateTime('contributed_at');
            $table->string('payment_method', 30);
            $table->text('notes')->nullable();
            $table->foreignId('recorded_by')
                ->constrained('users')
                ->restrictOnDelete();
            $table->string('status', 20)->default('active');
            $table->dateTime('cancelled_at')->nullable();
            $table->foreignId('cancelled_by')
                ->nullable()
                ->constrained('users')
                ->nullOnDelete();
            $table->text('cancellation_reason')->nullable();
            $table->timestamps();

            $table->index(['status', 'contributed_at']);
            $table->index(['currency_id', 'contributed_at']);
            $table->index(['category_id', 'contributed_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('contributions');
    }
};
