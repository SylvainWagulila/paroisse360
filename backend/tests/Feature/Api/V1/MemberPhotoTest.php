<?php

namespace Tests\Feature\Api\V1;

use App\Models\Member;
use App\Models\User;
use App\Services\MemberPhotoService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Illuminate\Testing\TestResponse;
use Tests\TestCase;

class MemberPhotoTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        Storage::fake('local');
        $this->seed();
    }

    private function createUserWithRole(string $role, bool $active = true): User
    {
        $user = User::factory()->create([
            'is_active' => $active,
        ]);
        $user->syncRoles([$role]);

        return $user;
    }

    private function token(User $user): string
    {
        return $user->createToken('mobile')->plainTextToken;
    }

    private function upload(User $user, Member $member, UploadedFile $photo): TestResponse
    {
        return $this->withHeaders([
            'Authorization' => 'Bearer '.$this->token($user),
            'Accept' => 'application/json',
        ])->post('/api/v1/members/'.$member->id.'/photo', [
            'photo' => $photo,
        ]);
    }

    private function viewPhoto(User $user, Member $member): TestResponse
    {
        return $this->withHeader('Authorization', 'Bearer '.$this->token($user))
            ->get('/api/v1/members/'.$member->id.'/photo');
    }

    public function test_authorized_user_can_upload_a_valid_jpeg_photo(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $member = Member::factory()->create();

        $response = $this->upload(
            $user,
            $member,
            UploadedFile::fake()->image('portrait.jpg', 600, 800),
        );

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.has_photo', true)
            ->assertJsonPath('data.photo_url', '/api/v1/members/'.$member->id.'/photo')
            ->assertJsonMissingPath('data.photo_path');

        $member->refresh();
        $this->assertNotNull($member->photo_path);
        $this->assertStringStartsWith('members/photos/', $member->photo_path);
        $this->assertStringNotContainsString('portrait.jpg', $member->photo_path);
        $this->assertTrue(Storage::disk('local')->exists($member->photo_path));
        $this->assertStringNotContainsString(storage_path(), $response->getContent());
        $this->assertDatabaseHas('activity_logs', [
            'action' => 'member.photo.updated',
            'subject_id' => $member->id,
        ]);
    }

    public function test_authorized_user_can_upload_a_valid_webp_photo(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $member = Member::factory()->create();

        $this->upload(
            $user,
            $member,
            UploadedFile::fake()->image('portrait.webp', 300, 400),
        )->assertOk();

        $member->refresh();
        $this->assertNotNull($member->photo_path);
        $this->assertStringEndsWith('.webp', $member->photo_path);
    }

    public function test_non_image_file_is_rejected(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $member = Member::factory()->create();

        $this->upload(
            $user,
            $member,
            UploadedFile::fake()->create('document.pdf', 10, 'application/pdf'),
        )->assertUnprocessable()
            ->assertJsonPath('code', 'VALIDATION_ERROR')
            ->assertJsonValidationErrors(['photo']);

        $member->refresh();
        $this->assertNull($member->photo_path);
        $this->assertSame([], Storage::disk('local')->allFiles());
    }

    public function test_unsupported_image_format_is_rejected(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $member = Member::factory()->create();

        $this->upload(
            $user,
            $member,
            UploadedFile::fake()->image('animation.gif', 100, 100),
        )->assertUnprocessable()
            ->assertJsonValidationErrors(['photo']);

        $member->refresh();
        $this->assertNull($member->photo_path);
        $this->assertSame([], Storage::disk('local')->allFiles());
    }

    public function test_file_larger_than_five_megabytes_is_rejected(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $member = Member::factory()->create();

        $this->upload(
            $user,
            $member,
            UploadedFile::fake()->image('large.jpg', 600, 800)->size(6000),
        )->assertUnprocessable()
            ->assertJsonValidationErrors(['photo']);

        $member->refresh();
        $this->assertNull($member->photo_path);
    }

    public function test_replacing_a_photo_deletes_the_old_private_file(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $member = Member::factory()->create();

        $this->upload($user, $member, UploadedFile::fake()->image('first.jpg', 300, 400))->assertOk();
        $member->refresh();
        $oldPath = $member->photo_path;
        $this->assertNotNull($oldPath);
        $this->assertTrue(Storage::disk('local')->exists($oldPath));

        $this->upload($user, $member, UploadedFile::fake()->image('second.png', 500, 500))->assertOk();

        $member->refresh();
        $newPath = $member->photo_path;

        $this->assertNotNull($newPath);
        $this->assertNotSame($oldPath, $newPath);
        $this->assertFalse(Storage::disk('local')->exists($oldPath));
        $this->assertTrue(Storage::disk('local')->exists($newPath));
        $this->assertCount(1, Storage::disk('local')->allFiles());
    }

    public function test_deleting_a_photo_removes_the_file_but_keeps_the_member(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $member = Member::factory()->create();

        $this->upload($user, $member, UploadedFile::fake()->image('portrait.jpg', 300, 400))->assertOk();
        $member->refresh();
        $path = $member->photo_path;
        $this->assertNotNull($path);

        $this->withHeader('Authorization', 'Bearer '.$this->token($user))
            ->deleteJson('/api/v1/members/'.$member->id.'/photo')
            ->assertOk()
            ->assertJsonPath('data.has_photo', false)
            ->assertJsonPath('data.photo_url', null);

        $member->refresh();
        $this->assertNull($member->photo_path);
        $this->assertFalse(Storage::disk('local')->exists($path));
        $this->assertDatabaseHas('members', ['id' => $member->id]);
        $this->assertDatabaseHas('activity_logs', [
            'action' => 'member.photo.deleted',
            'subject_id' => $member->id,
        ]);
    }

    public function test_upload_requires_authentication(): void
    {
        $member = Member::factory()->create();

        $this->post('/api/v1/members/'.$member->id.'/photo', [
            'photo' => UploadedFile::fake()->image('portrait.jpg'),
        ], ['Accept' => 'application/json'])
            ->assertUnauthorized()
            ->assertJsonPath('code', 'UNAUTHENTICATED');
    }

    public function test_upload_is_forbidden_without_members_update_permission(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $member = Member::factory()->create();

        $this->upload($user, $member, UploadedFile::fake()->image('portrait.jpg'))
            ->assertForbidden()
            ->assertJsonPath('code', 'FORBIDDEN');

        $this->assertSame([], Storage::disk('local')->allFiles());
    }

    public function test_photo_view_requires_authentication_and_members_view_permission(): void
    {
        $member = Member::factory()->create();

        $this->getJson('/api/v1/members/'.$member->id.'/photo')
            ->assertUnauthorized();

        $user = User::factory()->create(['is_active' => true]);
        $this->viewPhoto($user, $member)
            ->assertForbidden()
            ->assertJsonPath('code', 'FORBIDDEN');
    }

    public function test_authorized_user_can_view_the_private_photo_without_absolute_path_leak(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $member = Member::factory()->create();

        $this->upload($user, $member, UploadedFile::fake()->image('portrait.jpg', 300, 400))->assertOk();

        $response = $this->viewPhoto($user, $member);

        $response->assertOk();
        $response->assertHeader('Content-Type', 'image/jpeg');
        $response->assertHeader('X-Content-Type-Options', 'nosniff');
        $this->assertStringStartsWith("\xFF\xD8", $response->streamedContent());
        $this->assertStringNotContainsString(storage_path(), (string) $response->headers->get('Content-Disposition'));
    }

    public function test_viewing_a_member_without_photo_returns_a_controlled_404(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $member = Member::factory()->create();

        $this->viewPhoto($user, $member)
            ->assertNotFound()
            ->assertJsonPath('code', 'PHOTO_NOT_FOUND');
    }

    public function test_deleting_a_missing_photo_returns_a_controlled_404(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $member = Member::factory()->create();

        $this->withHeader('Authorization', 'Bearer '.$this->token($user))
            ->deleteJson('/api/v1/members/'.$member->id.'/photo')
            ->assertNotFound()
            ->assertJsonPath('code', 'PHOTO_NOT_FOUND');
    }

    public function test_delete_photo_requires_authentication_and_members_update_permission(): void
    {
        $member = Member::factory()->create();

        $this->deleteJson('/api/v1/members/'.$member->id.'/photo')
            ->assertUnauthorized()
            ->assertJsonPath('code', 'UNAUTHENTICATED');

        $user = $this->createUserWithRole('tresorier');

        $this->withHeader('Authorization', 'Bearer '.$this->token($user))
            ->deleteJson('/api/v1/members/'.$member->id.'/photo')
            ->assertForbidden()
            ->assertJsonPath('code', 'FORBIDDEN');
    }

    public function test_failed_database_update_cleans_the_new_photo_file(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $member = Member::factory()->create();

        Member::saving(function (): void {
            throw new \RuntimeException('Simulated database failure.');
        });

        try {
            app(MemberPhotoService::class)->upload(
                member: $member,
                photo: UploadedFile::fake()->image('portrait.jpg', 300, 400),
                actor: $user,
            );

            $this->fail('Une exception de base de données était attendue.');
        } catch (\RuntimeException $exception) {
            $this->assertSame('Simulated database failure.', $exception->getMessage());
        }

        $this->assertSame([], Storage::disk('local')->allFiles());
        $this->assertNull($member->fresh()->photo_path);
    }

    public function test_photo_endpoints_return_404_for_an_unknown_member(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $unknownMember = new Member;
        $unknownMember->id = 999999;

        $this->upload(
            $user,
            $unknownMember,
            UploadedFile::fake()->image('portrait.jpg'),
        )->assertNotFound();

        $this->viewPhoto($user, $unknownMember)
            ->assertNotFound();
    }
}
