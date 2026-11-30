<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Spatie\Permission\Models\Permission;
use Spatie\Permission\Models\Role;
use Spatie\Permission\PermissionRegistrar;

class RolesAndPermissionsSeeder extends Seeder
{
    /**
     * Initial permission matrix derived from the SFD and the API contract.
     * The definitive matrix remains to be validated by the project owner.
     */
    private const PERMISSIONS = [
        'dashboard.view',
        'members.view',
        'members.create',
        'members.update',
        'members.archive',
        'members.restore',
        'events.view',
        'events.create',
        'events.update',
        'events.cancel',
        'contributions.view',
        'contributions.create',
        'contributions.update',
        'contributions.cancel',
        'expenses.view',
        'expenses.create',
        'expenses.update',
        'expenses.cancel',
        'reports.financial.view',
        'reports.financial.export',
        'users.view',
        'users.create',
        'users.update',
        'users.deactivate',
        'users.manage_roles',
        'settings.view',
        'settings.update',
    ];

    private const ROLES = [
        'admin_paroisse' => self::PERMISSIONS,
        'tresorier' => [
            'dashboard.view',
            'members.view',
            'events.view',
            'contributions.view',
            'contributions.create',
            'contributions.update',
            'contributions.cancel',
            'expenses.view',
            'expenses.create',
            'expenses.update',
            'expenses.cancel',
            'reports.financial.view',
            'reports.financial.export',
        ],
        'secretaire' => [
            'dashboard.view',
            'members.view',
            'members.create',
            'members.update',
            'members.archive',
            'members.restore',
            'events.view',
            'events.create',
            'events.update',
            'events.cancel',
        ],
        'responsable_activites' => [
            'dashboard.view',
            'members.view',
            'events.view',
            'events.create',
            'events.update',
            'events.cancel',
            'contributions.view',
            'expenses.view',
        ],
    ];

    public function run(): void
    {
        app(PermissionRegistrar::class)->forgetCachedPermissions();

        foreach (self::PERMISSIONS as $permission) {
            Permission::firstOrCreate([
                'name' => $permission,
                'guard_name' => 'web',
            ]);
        }

        foreach (self::ROLES as $roleName => $permissions) {
            $role = Role::firstOrCreate([
                'name' => $roleName,
                'guard_name' => 'web',
            ]);

            $role->syncPermissions($permissions);
        }

        app(PermissionRegistrar::class)->forgetCachedPermissions();
    }
}
