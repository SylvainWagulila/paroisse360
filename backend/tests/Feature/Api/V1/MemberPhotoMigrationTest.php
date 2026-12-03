<?php

namespace Tests\Feature\Api\V1;

use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class MemberPhotoMigrationTest extends TestCase
{
    public function test_photo_path_migration_is_additive_and_preserves_existing_members(): void
    {
        $connectionName = 'photo_migration_test';
        $previousDefault = config('database.default');

        config([
            'database.connections.'.$connectionName => [
                'driver' => 'sqlite',
                'database' => ':memory:',
                'prefix' => '',
                'foreign_key_constraints' => false,
            ],
        ]);

        DB::purge($connectionName);

        $connection = DB::connection($connectionName);
        $schema = $connection->getSchemaBuilder();

        $schema->create('members', function (Blueprint $table): void {
            $table->id();
            $table->string('member_number', 30)->unique();
            $table->string('last_name', 100);
            $table->timestamps();
        });

        $connection->table('members')->insert([
            'member_number' => 'MEM-000001',
            'last_name' => 'Membre existant',
            'created_at' => now(),
            'updated_at' => now(),
        ]);

        config(['database.default' => $connectionName]);

        try {
            $migration = require database_path(
                'migrations/2026_12_03_000000_add_photo_path_to_members_table.php',
            );
            $migration->up();

            $this->assertTrue($schema->hasColumn('members', 'photo_path'));

            $member = $connection->table('members')
                ->where('member_number', 'MEM-000001')
                ->first();

            $this->assertNotNull($member);
            $this->assertSame('Membre existant', $member->last_name);
            $this->assertNull($member->photo_path);
        } finally {
            config(['database.default' => $previousDefault]);
            DB::purge($connectionName);
        }
    }
}
