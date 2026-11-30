<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('expenses', function (Blueprint $table) {
            $table->id();
            $table->string('reference', 40)->unique();
            $table->string('label', 180);
            $table->foreignId('category_id')
                ->constrained('expense_categories')
                ->restrictOnDelete();
            $table->foreignId('event_id')
                ->nullable()
                ->constrained('events')
                ->restrictOnDelete();
            $table->foreignId('currency_id')
                ->constrained('currencies')
                ->restrictOnDelete();
            $table->decimal('amount', 15, 2);
            $table->dateTime('spent_at');
            $table->string('payment_method', 30);
            $table->text('description')->nullable();
            $table->string('receipt_path', 255)->nullable();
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

            $table->index(['status', 'spent_at']);
            $table->index(['currency_id', 'spent_at']);
            $table->index(['category_id', 'spent_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('expenses');
    }
};
