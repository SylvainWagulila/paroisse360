<?php

namespace Tests\Feature\Api\V1;

use App\Models\Contribution;
use App\Models\ContributionCategory;
use App\Models\Currency;
use App\Models\Member;
use App\Models\MemberGroup;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class MemberTest extends TestCase
{
    use RefreshDatabase;

    private function createUserWithRole(string $role, bool $active = true): User
    {
        $this->seed();

        $user = User::factory()->create([
            'is_active' => $active,
        ]);
        $user->syncRoles([$role]);

        return $user;
    }

    public function test_authorized_user_can_list_active_members_with_pagination(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $token = $user->createToken('mobile')->plainTextToken;

        Member::factory()->count(18)->create(['status' => Member::STATUS_ACTIVE]);
        Member::factory()->count(3)->archived()->create();

        $response = $this->withToken($token)
            ->getJson('/api/v1/members?per_page=10&page=2');

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('meta.current_page', 2)
            ->assertJsonPath('meta.per_page', 10)
            ->assertJsonPath('meta.total', 18)
            ->assertJsonPath('meta.last_page', 2);

        $this->assertCount(8, $response->json('data'));
    }

    public function test_list_excludes_archived_members_by_default_and_can_filter_archived(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $token = $user->createToken('mobile')->plainTextToken;

        $activeMember = Member::factory()->create([
            'last_name' => 'Actif',
            'status' => Member::STATUS_ACTIVE,
        ]);
        $archivedMember = Member::factory()->archived()->create([
            'last_name' => 'Archive',
        ]);

        $activeResponse = $this->withToken($token)->getJson('/api/v1/members');
        $activeResponse->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $activeMember->id);

        $archivedResponse = $this->withToken($token)->getJson('/api/v1/members?status=archived');
        $archivedResponse->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $archivedMember->id)
            ->assertJsonPath('data.0.status', Member::STATUS_ARCHIVED);
    }

    public function test_list_supports_search_and_filters(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $token = $user->createToken('mobile')->plainTextToken;

        $group = MemberGroup::factory()->create(['name' => 'Chorale']);

        $matching = Member::factory()->create([
            'member_number' => 'MEM-000101',
            'last_name' => 'Mugabo',
            'first_name' => 'Jean',
            'phone' => '+243990000111',
            'email' => 'jean.mugabo@paroisse.com',
            'gender' => 'male',
        ]);
        $matching->memberGroups()->attach($group->id);

        Member::factory()->create([
            'member_number' => 'MEM-000102',
            'last_name' => 'Kabuya',
            'first_name' => 'Marie',
            'gender' => 'female',
        ]);

        $this->withToken($token)
            ->getJson('/api/v1/members?search=Mugabo&gender=male&group_id='.$group->id)
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $matching->id);

        $this->withToken($token)
            ->getJson('/api/v1/members?search=MEM-000101')
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $matching->id);

        $this->withToken($token)
            ->getJson('/api/v1/members?search=990000111')
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $matching->id);
    }

    public function test_list_validates_query_parameters(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $token = $user->createToken('mobile')->plainTextToken;

        $this->withToken($token)
            ->getJson('/api/v1/members?status=invalid&per_page=500')
            ->assertStatus(422)
            ->assertJsonPath('code', 'VALIDATION_ERROR')
            ->assertJsonValidationErrors(['status', 'per_page']);
    }

    public function test_authorized_user_can_view_member_details_without_sensitive_data(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $user->createToken('mobile')->plainTextToken;

        $archiver = User::factory()->create(['name' => 'Secrétaire Test']);
        $member = Member::factory()->create([
            'status' => Member::STATUS_ARCHIVED,
            'archived_at' => now(),
            'archived_by' => $archiver->id,
        ]);

        $response = $this->withToken($token)->getJson('/api/v1/members/'.$member->id);

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.id', $member->id)
            ->assertJsonPath('data.member_number', $member->member_number)
            ->assertJsonPath('data.archived_by', $archiver->id)
            ->assertJsonPath('data.archived_by_user.name', 'Secrétaire Test')
            ->assertJsonMissingPath('data.archived_by_user.password')
            ->assertJsonMissingPath('data.archived_by_user.email');
    }

    public function test_view_non_existent_member_returns_not_found(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $token = $user->createToken('mobile')->plainTextToken;

        $this->withToken($token)
            ->getJson('/api/v1/members/999999')
            ->assertStatus(404)
            ->assertJsonPath('code', 'NOT_FOUND');
    }

    public function test_authorized_user_can_create_member_with_server_generated_number(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $token = $user->createToken('mobile')->plainTextToken;

        $payload = [
            'last_name' => 'Kambale',
            'post_name' => 'Paluku',
            'first_name' => 'Jean',
            'phone' => '+243900000001',
            'email' => 'jean.kambale@example.com',
            'gender' => 'male',
            'birth_date' => '1995-05-12',
            'address' => 'Goma, Himbi',
            'notes' => 'Membre actif de la paroisse',
        ];

        $response = $this->withToken($token)->postJson('/api/v1/members', $payload);

        $response->assertStatus(201)
            ->assertJsonPath('success', true)
            ->assertJsonPath('message', 'Fidèle créé avec succès.')
            ->assertJsonPath('data.last_name', 'Kambale')
            ->assertJsonPath('data.first_name', 'Jean')
            ->assertJsonPath('data.status', Member::STATUS_ACTIVE);

        $memberNumber = $response->json('data.member_number');
        $this->assertMatchesRegularExpression('/^MEM-\d{6}$/', $memberNumber);

        $this->assertDatabaseHas('members', [
            'member_number' => $memberNumber,
            'last_name' => 'Kambale',
            'first_name' => 'Jean',
            'status' => Member::STATUS_ACTIVE,
        ]);

        $this->assertDatabaseHas('activity_logs', [
            'user_id' => $user->id,
            'action' => 'member.created',
            'subject_type' => Member::class,
            'subject_id' => $response->json('data.id'),
        ]);
    }

    public function test_consecutive_member_creations_generate_unique_member_numbers(): void
    {
        $user = $this->createUserWithRole('admin_paroisse');
        $token = $user->createToken('mobile')->plainTextToken;

        Member::factory()->create(['member_number' => 'MEM-000001']);
        Member::factory()->create(['member_number' => 'MEM-000002']);

        $first = $this->withToken($token)->postJson('/api/v1/members', [
            'last_name' => 'Bahati',
            'first_name' => 'Luc',
        ]);
        $second = $this->withToken($token)->postJson('/api/v1/members', [
            'last_name' => 'Amani',
            'first_name' => 'Paul',
        ]);

        $first->assertStatus(201);
        $second->assertStatus(201);

        $this->assertNotSame(
            $first->json('data.member_number'),
            $second->json('data.member_number'),
        );
    }

    public function test_create_member_validates_required_fields_and_formats(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $token = $user->createToken('mobile')->plainTextToken;

        $response = $this->withToken($token)->postJson('/api/v1/members', [
            'last_name' => '',
            'first_name' => '',
            'email' => 'not-an-email',
            'phone' => 'invalid-phone-abc',
            'gender' => 'unknown',
            'birth_date' => now()->addDay()->toDateString(),
        ]);

        $response->assertStatus(422)
            ->assertJsonPath('code', 'VALIDATION_ERROR')
            ->assertJsonValidationErrors([
                'last_name',
                'first_name',
                'email',
                'phone',
                'gender',
                'birth_date',
            ]);
    }

    public function test_user_without_create_permission_cannot_create_member(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $user->createToken('mobile')->plainTextToken;

        $this->withToken($token)
            ->postJson('/api/v1/members', [
                'last_name' => 'Kambale',
                'first_name' => 'Jean',
            ])
            ->assertStatus(403)
            ->assertJsonPath('code', 'FORBIDDEN');
    }

    public function test_authorized_user_can_update_member_and_cannot_change_member_number(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $token = $user->createToken('mobile')->plainTextToken;

        $member = Member::factory()->create([
            'member_number' => 'MEM-000050',
            'last_name' => 'Ancien',
            'first_name' => 'Jean',
        ]);

        $this->withToken($token)
            ->putJson('/api/v1/members/'.$member->id, [
                'member_number' => 'MEM-999999',
            ])
            ->assertStatus(422)
            ->assertJsonPath('code', 'VALIDATION_ERROR')
            ->assertJsonValidationErrors(['member_number']);

        $response = $this->withToken($token)
            ->putJson('/api/v1/members/'.$member->id, [
                'last_name' => 'Nouveau',
                'phone' => '+243900000099',
                'address' => 'Goma, Katindo',
            ]);

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.last_name', 'Nouveau')
            ->assertJsonPath('data.member_number', 'MEM-000050');

        $this->assertDatabaseHas('members', [
            'id' => $member->id,
            'member_number' => 'MEM-000050',
            'last_name' => 'Nouveau',
            'phone' => '+243900000099',
        ]);

        $this->assertDatabaseHas('activity_logs', [
            'user_id' => $user->id,
            'action' => 'member.updated',
            'subject_type' => Member::class,
            'subject_id' => $member->id,
        ]);
    }

    public function test_update_non_existent_member_returns_not_found(): void
    {
        $secretaire = $this->createUserWithRole('secretaire');

        $this->withToken($secretaire->createToken('mobile')->plainTextToken)
            ->putJson('/api/v1/members/999999', ['last_name' => 'Test'])
            ->assertStatus(404)
            ->assertJsonPath('code', 'NOT_FOUND');
    }

    public function test_user_without_update_permission_cannot_update_member(): void
    {
        $tresorier = $this->createUserWithRole('tresorier');
        $member = Member::factory()->create();

        $this->withToken($tresorier->createToken('mobile')->plainTextToken)
            ->putJson('/api/v1/members/'.$member->id, ['last_name' => 'Test'])
            ->assertStatus(403)
            ->assertJsonPath('code', 'FORBIDDEN');
    }

    public function test_authorized_user_can_archive_member_and_preserve_contributions(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $token = $user->createToken('mobile')->plainTextToken;

        $member = Member::factory()->create(['status' => Member::STATUS_ACTIVE]);
        $category = ContributionCategory::factory()->create();
        $currency = Currency::factory()->create();

        $contribution = Contribution::factory()->create([
            'member_id' => $member->id,
            'category_id' => $category->id,
            'currency_id' => $currency->id,
            'recorded_by' => $user->id,
        ]);

        $response = $this->withToken($token)
            ->postJson('/api/v1/members/'.$member->id.'/archive', [
                'reason' => 'Déménagement dans une autre paroisse',
            ]);

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.status', Member::STATUS_ARCHIVED)
            ->assertJsonPath('data.archived_by', $user->id);

        $member->refresh();
        $this->assertSame(Member::STATUS_ARCHIVED, $member->status);
        $this->assertNotNull($member->archived_at);
        $this->assertSame($user->id, $member->archived_by);

        $this->assertDatabaseHas('contributions', [
            'id' => $contribution->id,
            'member_id' => $member->id,
        ]);

        $this->assertDatabaseHas('activity_logs', [
            'user_id' => $user->id,
            'action' => 'member.archived',
            'subject_type' => Member::class,
            'subject_id' => $member->id,
        ]);

        $this->withToken($token)
            ->getJson('/api/v1/members')
            ->assertOk()
            ->assertJsonPath('meta.total', 0);
    }

    public function test_archiving_already_archived_member_returns_conflict(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $member = Member::factory()->archived()->create();

        $this->withToken($user->createToken('mobile')->plainTextToken)
            ->postJson('/api/v1/members/'.$member->id.'/archive')
            ->assertStatus(409)
            ->assertJsonPath('code', 'CONFLICT');
    }

    public function test_authorized_user_can_restore_archived_member(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $token = $user->createToken('mobile')->plainTextToken;

        $member = Member::factory()->archived()->create();

        $response = $this->withToken($token)
            ->postJson('/api/v1/members/'.$member->id.'/restore');

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.status', Member::STATUS_ACTIVE)
            ->assertJsonPath('data.archived_at', null)
            ->assertJsonPath('data.archived_by', null);

        $member->refresh();
        $this->assertSame(Member::STATUS_ACTIVE, $member->status);
        $this->assertNull($member->archived_at);
        $this->assertNull($member->archived_by);

        $this->assertDatabaseHas('activity_logs', [
            'user_id' => $user->id,
            'action' => 'member.restored',
            'subject_type' => Member::class,
            'subject_id' => $member->id,
        ]);
    }

    public function test_restoring_active_member_returns_conflict(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $member = Member::factory()->create(['status' => Member::STATUS_ACTIVE]);

        $this->withToken($user->createToken('mobile')->plainTextToken)
            ->postJson('/api/v1/members/'.$member->id.'/restore')
            ->assertStatus(409)
            ->assertJsonPath('code', 'CONFLICT');
    }

    public function test_archive_and_restore_require_permissions(): void
    {
        $tresorier = $this->createUserWithRole('tresorier');
        $token = $tresorier->createToken('mobile')->plainTextToken;
        $member = Member::factory()->create(['status' => Member::STATUS_ACTIVE]);
        $archived = Member::factory()->archived()->create();

        $this->withToken($token)
            ->postJson('/api/v1/members/'.$member->id.'/archive')
            ->assertStatus(403)
            ->assertJsonPath('code', 'FORBIDDEN');

        $this->withToken($token)
            ->postJson('/api/v1/members/'.$archived->id.'/restore')
            ->assertStatus(403)
            ->assertJsonPath('code', 'FORBIDDEN');
    }

    public function test_unauthenticated_users_are_rejected_on_all_member_endpoints(): void
    {
        $member = Member::factory()->create();

        $endpoints = [
            ['GET', '/api/v1/members'],
            ['POST', '/api/v1/members'],
            ['GET', '/api/v1/members/'.$member->id],
            ['PUT', '/api/v1/members/'.$member->id],
            ['POST', '/api/v1/members/'.$member->id.'/archive'],
            ['POST', '/api/v1/members/'.$member->id.'/restore'],
        ];

        foreach ($endpoints as [$method, $uri]) {
            $this->json($method, $uri)
                ->assertStatus(401)
                ->assertJsonPath('code', 'UNAUTHENTICATED');
        }
    }

    public function test_inactive_users_are_rejected_on_all_member_endpoints(): void
    {
        $inactive = $this->createUserWithRole('admin_paroisse', active: false);
        $inactiveToken = $inactive->createToken('mobile')->plainTextToken;
        $member = Member::factory()->create();

        $endpoints = [
            ['GET', '/api/v1/members'],
            ['POST', '/api/v1/members'],
            ['GET', '/api/v1/members/'.$member->id],
            ['PUT', '/api/v1/members/'.$member->id],
            ['POST', '/api/v1/members/'.$member->id.'/archive'],
            ['POST', '/api/v1/members/'.$member->id.'/restore'],
        ];

        foreach ($endpoints as [$method, $uri]) {
            $this->withToken($inactiveToken)
                ->json($method, $uri)
                ->assertStatus(403)
                ->assertJsonPath('code', 'ACCOUNT_INACTIVE');
        }
    }
}
