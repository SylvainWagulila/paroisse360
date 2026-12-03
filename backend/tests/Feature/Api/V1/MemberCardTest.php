<?php

namespace Tests\Feature\Api\V1;

use App\Models\ActivityLog;
use App\Models\Member;
use App\Models\ParishSetting;
use App\Models\User;
use App\Services\MemberCardService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\File;
use Illuminate\Support\Facades\Storage;
use Illuminate\Testing\TestResponse;
use Tests\TestCase;

class MemberCardTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        config([
            'paroisse360.cards.verification_base_url' => 'https://cards.paroisse360.test',
        ]);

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

    private function cardRequest(User $user, Member $member): TestResponse
    {
        return $this->withHeader('Authorization', 'Bearer '.$this->token($user))
            ->get('/api/v1/members/'.$member->id.'/card/pdf');
    }

    public function test_member_card_requires_authentication(): void
    {
        $member = Member::factory()->create();

        $response = $this->getJson('/api/v1/members/'.$member->id.'/card/pdf');

        $response->assertUnauthorized();
        $response->assertJsonPath('code', 'UNAUTHENTICATED');
    }

    public function test_member_card_is_forbidden_without_members_view_permission(): void
    {
        $user = User::factory()->create(['is_active' => true]);
        $member = Member::factory()->create();

        $response = $this->cardRequest($user, $member);

        $response->assertForbidden();
        $response->assertJsonPath('code', 'FORBIDDEN');
        $this->assertDatabaseCount('activity_logs', 0);
    }

    public function test_member_card_is_forbidden_for_inactive_accounts(): void
    {
        $user = $this->createUserWithRole('secretaire', active: false);
        $member = Member::factory()->create();

        $this->cardRequest($user, $member)
            ->assertForbidden()
            ->assertJsonPath('code', 'ACCOUNT_INACTIVE');

        $this->assertDatabaseCount('activity_logs', 0);
    }

    public function test_member_card_is_forbidden_for_a_deleted_member_identifier(): void
    {
        $user = $this->createUserWithRole('secretaire');

        $response = $this->withHeader('Authorization', 'Bearer '.$this->token($user))
            ->getJson('/api/v1/members/999999/card/pdf');

        $response->assertNotFound();
        $response->assertJsonPath('code', 'NOT_FOUND');
        $this->assertDatabaseCount('activity_logs', 0);
    }

    public function test_secretary_can_download_a_valid_pdf_card_with_expected_headers(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $member = Member::factory()->create([
            'member_number' => 'MEM-000123',
            'last_name' => 'Kabasele',
            'post_name' => 'Mukendi',
            'first_name' => 'Jean',
        ]);

        $response = $this->cardRequest($user, $member);

        $response->assertOk();
        $response->assertHeader('Content-Type', 'application/pdf');
        $response->assertHeader(
            'Content-Disposition',
            'attachment; filename="carte-membre_MEM-000123.pdf"',
        );
        $response->assertHeader('X-Content-Type-Options', 'nosniff');

        $cacheControl = $response->headers->get('Cache-Control');
        $this->assertIsString($cacheControl);

        foreach (['no-store', 'no-cache', 'must-revalidate', 'private'] as $directive) {
            $this->assertStringContainsString($directive, $cacheControl);
        }

        $content = $response->getContent();
        $this->assertIsString($content);
        $this->assertStringStartsWith('%PDF-', $content);
        $this->assertStringEndsWith("%%EOF\n", $content);
        $this->assertSame((string) strlen($content), $response->headers->get('Content-Length'));
    }

    public function test_member_card_generation_is_traced_in_activity_log(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $member = Member::factory()->create(['member_number' => 'MEM-000456']);

        $this->cardRequest($user, $member)->assertOk();

        $log = ActivityLog::query()->where('action', 'member.card.generated')->first();

        $this->assertNotNull($log);
        $this->assertSame($user->id, $log->user_id);
        $this->assertSame(Member::class, $log->subject_type);
        $this->assertSame($member->id, $log->subject_id);
        $this->assertSame('MEM-000456', $log->metadata['member_number']);
        $this->assertSame('carte-membre_MEM-000456.pdf', $log->metadata['filename']);
    }

    public function test_member_card_can_be_generated_without_optional_fields_or_photo(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $member = Member::factory()->create([
            'member_number' => 'MEM-000789',
            'last_name' => 'Nsimba',
            'post_name' => null,
            'first_name' => null,
            'phone' => null,
            'email' => null,
            'gender' => null,
            'birth_date' => null,
            'address' => null,
            'notes' => null,
        ]);

        $card = app(MemberCardService::class)->build($member);
        $html = view('reports.member-card', ['card' => $card])->render();

        $this->assertSame('Nsimba', $card['member']['full_name']);
        $this->assertSame('N', $card['member']['initials']);
        $this->assertNull($card['member']['photo']);
        $this->assertStringContainsString('Nsimba', $html);
        $this->assertStringContainsString('MEM-000789', $html);
        $this->assertStringContainsString('Actif', $html);
        $this->assertStringContainsString('qr-image', $html);
        $this->assertStringContainsString('Scanner pour vérifier', $html);
        $this->assertStringNotContainsString('Photo de', $html);
        $this->assertStringNotContainsString('<img class="avatar-photo"', $html);
        $this->assertStringNotContainsString('<img class="brand-logo"', $html);

        $response = $this->cardRequest($user, $member);

        $response->assertOk();
        $pdf = (string) $response->getContent();
        $this->assertStringStartsWith('%PDF-', $pdf);
        $this->assertStringContainsString('/Subtype /Image', $pdf);
        $this->assertMatchesRegularExpression(
            '/\/MediaBox\s*\[\s*0(?:\.0+)?\s+0(?:\.0+)?\s+242\.\d+\s+153\.\d+\s*\]/',
            $pdf,
        );
    }

    public function test_card_generation_is_rejected_when_the_public_verification_url_is_local(): void
    {
        config([
            'paroisse360.cards.verification_base_url' => 'http://localhost:8000',
        ]);

        $user = $this->createUserWithRole('secretaire');
        $member = Member::factory()->create();

        $this->cardRequest($user, $member)
            ->assertStatus(500)
            ->assertJsonPath('code', 'CARD_VERIFICATION_URL_INVALID');
    }

    public function test_service_builds_identity_from_available_member_and_parish_fields(): void
    {
        $member = Member::factory()->create([
            'member_number' => 'MEM-000999',
            'last_name' => 'Kabasele',
            'post_name' => 'Mukendi',
            'first_name' => 'Jean',
            'registration_date' => '2025-03-14',
        ]);

        $card = app(MemberCardService::class)->build($member);

        $this->assertSame('Kabasele Mukendi Jean', $card['member']['full_name']);
        $this->assertSame('JK', $card['member']['initials']);
        $this->assertSame('MEM-000999', $card['member']['member_number']);
        $this->assertSame('Actif', $card['member']['status']['label']);
        $this->assertSame('14/03/2025', $card['member']['registration_date']);
        $this->assertNull($card['member']['photo']);
        $this->assertNotEmpty($card['parish']['name']);
        $this->assertNull($card['parish']['logo']);
        $this->assertStringStartsWith(
            'https://cards.paroisse360.test/api/v1/public/member-verifications/',
            $card['verification']['url'],
        );
        $this->assertStringContainsString('signature=', $card['verification']['url']);
        $this->assertStringStartsWith('data:image/png;base64,', $card['verification']['qr']);
    }

    public function test_member_card_embeds_a_private_photo_when_available(): void
    {
        Storage::fake('local');

        $user = $this->createUserWithRole('secretaire');
        $member = Member::factory()->create([
            'member_number' => 'MEM-000555',
            'last_name' => 'Kabasele',
            'post_name' => null,
            'first_name' => 'Jean',
        ]);

        Storage::disk('local')->put(
            'members/photos/member.jpg',
            $this->jpegBytes(600, 800),
        );
        $member->forceFill(['photo_path' => 'members/photos/member.jpg'])->save();

        $card = app(MemberCardService::class)->build($member->fresh());
        $html = view('reports.member-card', ['card' => $card])->render();

        $this->assertIsString($card['member']['photo']);
        $this->assertStringStartsWith('data:image/jpeg;base64,', $card['member']['photo']);
        $this->assertLessThanOrEqual(48.0, $card['member']['photo_width']);
        $this->assertLessThanOrEqual(56.0, $card['member']['photo_height']);
        $this->assertStringContainsString('avatar-photo', $html);
        $this->assertStringContainsString('width: 42pt; height: 56pt;', $html);

        $response = $this->cardRequest($user, $member);

        $response->assertOk();
        $this->assertStringStartsWith('%PDF-', (string) $response->getContent());
        $this->assertStringContainsString('/Subtype /Image', (string) $response->getContent());
    }

    public function test_member_card_ignores_a_photo_path_without_a_file(): void
    {
        Storage::fake('local');

        $member = Member::factory()->create();
        $member->forceFill(['photo_path' => 'members/photos/missing.jpg'])->save();

        $card = app(MemberCardService::class)->build($member->fresh());
        $html = view('reports.member-card', ['card' => $card])->render();

        $this->assertNull($card['member']['photo']);
        $this->assertStringNotContainsString('<img class="avatar-photo"', $html);
        $this->assertStringContainsString('qr-image', $html);
    }

    public function test_service_embeds_a_safe_local_parish_logo_and_rejects_unsafe_paths(): void
    {
        $logoPath = storage_path('app/public/test-card-logo.png');
        File::ensureDirectoryExists(dirname($logoPath));
        File::put(
            $logoPath,
            (string) base64_decode(
                'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
                true,
            ),
        );

        $settings = ParishSetting::query()->firstOrFail();
        $member = Member::factory()->create();

        try {
            $settings->update(['logo_path' => 'test-card-logo.png']);

            $card = app(MemberCardService::class)->build($member);
            $html = view('reports.member-card', ['card' => $card])->render();

            $this->assertIsString($card['parish']['logo']);
            $this->assertStringStartsWith('data:image/png;base64,', $card['parish']['logo']);
            $this->assertStringContainsString('<img class="brand-logo"', $html);

            $settings->update(['logo_path' => '../../.env']);

            $unsafeCard = app(MemberCardService::class)->build($member);
            $this->assertNull($unsafeCard['parish']['logo']);
        } finally {
            File::delete($logoPath);
            $settings->update(['logo_path' => null]);
        }
    }

    public function test_service_reports_archived_status_without_hiding_it(): void
    {
        $member = Member::factory()->archived()->create([
            'last_name' => 'Kabuya',
            'first_name' => 'Marie',
        ]);

        $card = app(MemberCardService::class)->build($member);

        $this->assertSame('Archivé', $card['member']['status']['label']);
        $this->assertSame(Member::STATUS_ARCHIVED, $card['member']['status']['code']);
    }

    public function test_member_card_is_available_to_a_user_with_only_members_view_permission(): void
    {
        $user = User::factory()->create(['is_active' => true]);
        $user->givePermissionTo('members.view');
        $member = Member::factory()->create();

        $this->cardRequest($user, $member)->assertOk();
    }

    private function jpegBytes(int $width, int $height): string
    {
        $image = imagecreatetruecolor($width, $height);
        $this->assertNotFalse($image);

        ob_start();
        imagejpeg($image, null, 90);
        $bytes = ob_get_clean();
        imagedestroy($image);

        $this->assertIsString($bytes);
        $this->assertNotSame('', $bytes);

        return $bytes;
    }
}
