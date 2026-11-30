<?php

namespace Tests\Feature\Database;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Schema;
use Tests\TestCase;

class SchemaTest extends TestCase
{
    use RefreshDatabase;

    /**
     * @return array<int, string>
     */
    private function expectedTables(): array
    {
        return [
            'users',
            'password_reset_tokens',
            'sessions',
            'personal_access_tokens',
            'roles',
            'permissions',
            'model_has_roles',
            'model_has_permissions',
            'role_has_permissions',
            'currencies',
            'parish_settings',
            'members',
            'member_groups',
            'member_group_member',
            'events',
            'contribution_categories',
            'expense_categories',
            'contributions',
            'expenses',
            'activity_logs',
        ];
    }

    public function test_all_expected_tables_are_created_by_migrations(): void
    {
        foreach ($this->expectedTables() as $table) {
            $this->assertTrue(
                Schema::hasTable($table),
                "La table [{$table}] doit exister après les migrations.",
            );
        }
    }

    public function test_users_table_contains_documented_profile_fields(): void
    {
        foreach (['name', 'username', 'email', 'phone', 'password', 'is_active', 'last_login_at'] as $column) {
            $this->assertTrue(
                Schema::hasColumn('users', $column),
                "La colonne [users.{$column}] doit exister.",
            );
        }
    }

    public function test_business_tables_contain_expected_columns(): void
    {
        $columns = [
            'members' => ['member_number', 'last_name', 'post_name', 'first_name', 'registration_date', 'status', 'archived_at', 'archived_by'],
            'events' => ['title', 'starts_at', 'ends_at', 'manager_id', 'status', 'collection_target', 'target_currency_id'],
            'contributions' => ['reference', 'member_id', 'category_id', 'event_id', 'currency_id', 'amount', 'contributed_at', 'payment_method', 'recorded_by', 'status', 'cancellation_reason'],
            'expenses' => ['reference', 'label', 'category_id', 'event_id', 'currency_id', 'amount', 'spent_at', 'payment_method', 'recorded_by', 'status', 'cancellation_reason'],
            'activity_logs' => ['user_id', 'action', 'subject_type', 'subject_id', 'before', 'after', 'metadata', 'ip_address', 'created_at'],
        ];

        foreach ($columns as $table => $expected) {
            foreach ($expected as $column) {
                $this->assertTrue(
                    Schema::hasColumn($table, $column),
                    "La colonne [{$table}.{$column}] doit exister.",
                );
            }
        }
    }

    public function test_financial_amounts_use_a_decimal_compatible_type(): void
    {
        $amountType = strtolower(Schema::getColumnType('contributions', 'amount'));
        $expenseType = strtolower(Schema::getColumnType('expenses', 'amount'));
        $targetType = strtolower(Schema::getColumnType('events', 'collection_target'));

        foreach ([$amountType, $expenseType, $targetType] as $type) {
            $this->assertContains($type, ['decimal', 'numeric'], 'Les montants doivent utiliser un type décimal, jamais un flottant.');
        }
    }

    public function test_unique_constraints_are_present(): void
    {
        $this->assertUniqueIndexOn('currencies', ['code']);
        $this->assertUniqueIndexOn('members', ['member_number']);
        $this->assertUniqueIndexOn('contribution_categories', ['slug']);
        $this->assertUniqueIndexOn('expense_categories', ['slug']);
        $this->assertUniqueIndexOn('contributions', ['reference']);
        $this->assertUniqueIndexOn('expenses', ['reference']);
        $this->assertUniqueIndexOn('member_group_member', ['member_id', 'member_group_id']);
        $this->assertUniqueIndexOn('users', ['username']);
    }

    public function test_financial_foreign_keys_are_present(): void
    {
        $this->assertForeignKey('contributions', 'member_id', 'members');
        $this->assertForeignKey('contributions', 'category_id', 'contribution_categories');
        $this->assertForeignKey('contributions', 'event_id', 'events');
        $this->assertForeignKey('contributions', 'currency_id', 'currencies');
        $this->assertForeignKey('contributions', 'recorded_by', 'users');

        $this->assertForeignKey('expenses', 'category_id', 'expense_categories');
        $this->assertForeignKey('expenses', 'event_id', 'events');
        $this->assertForeignKey('expenses', 'currency_id', 'currencies');
        $this->assertForeignKey('expenses', 'recorded_by', 'users');

        $this->assertForeignKey('events', 'manager_id', 'users');
        $this->assertForeignKey('events', 'target_currency_id', 'currencies');

        $this->assertForeignKey('parish_settings', 'default_currency_id', 'currencies');
        $this->assertForeignKey('members', 'archived_by', 'users');
        $this->assertForeignKey('activity_logs', 'user_id', 'users');
    }

    /**
     * @param  array<int, string>  $columns
     */
    private function assertUniqueIndexOn(string $table, array $columns): void
    {
        $indexes = Schema::getIndexes($table);

        $found = collect($indexes)->contains(
            fn (array $index): bool => $index['unique'] === true
                && $index['columns'] === $columns,
        );

        $this->assertTrue($found, "Un index unique sur [{$table}](".implode(', ', $columns).') est requis.');
    }

    private function assertForeignKey(string $table, string $column, string $foreignTable): void
    {
        $foreignKeys = Schema::getForeignKeys($table);

        $found = collect($foreignKeys)->contains(
            fn (array $foreignKey): bool => $foreignKey['columns'] === [$column]
                && $foreignKey['foreign_table'] === $foreignTable,
        );

        $this->assertTrue($found, "La clé étrangère [{$table}.{$column}] vers [{$foreignTable}] est requise.");
    }
}
