<?php

namespace Tests\Feature\Api\V1;

use App\Exceptions\ApiBusinessException;
use App\Models\Member;
use App\Reporting\MemberCardPdfRenderer;
use App\Services\MemberCardService;
use App\Services\MemberVerificationUrlService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class MemberCardVerificationTest extends TestCase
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

    private function verificationUrl(Member $member): string
    {
        return app(MemberVerificationUrlService::class)->for($member);
    }

    public function test_signed_url_verifies_an_active_member_and_exposes_only_minimal_data(): void
    {
        $member = Member::factory()->create([
            'member_number' => 'MEM-000321',
            'last_name' => 'Kabasele',
            'post_name' => null,
            'first_name' => 'Jean',
            'phone' => '+243990000111',
            'email' => 'jean.kabasele@example.test',
            'address' => 'Avenue Secrète 12',
            'birth_date' => '1990-01-01',
            'notes' => 'Information confidentielle',
        ]);

        $url = $this->verificationUrl($member);

        $this->assertStringStartsWith(
            'https://cards.paroisse360.test/api/v1/public/member-verifications/',
            $url,
        );
        $this->assertStringContainsString('signature=', $url);
        $this->assertStringNotContainsString('expires=', $url);
        $this->assertStringNotContainsString($member->phone, $url);
        $this->assertStringNotContainsString($member->email, $url);
        $this->assertStringNotContainsString($member->address, $url);
        $this->assertStringNotContainsString($member->member_number, $url);
        $this->assertStringNotContainsString($member->last_name, $url);

        $response = $this->getJson($url);

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.card_valid', true)
            ->assertJsonPath('data.member.full_name', 'Kabasele Jean')
            ->assertJsonPath('data.member.member_number', 'MEM-000321')
            ->assertJsonPath('data.member.parish_name', 'Paroisse360')
            ->assertJsonPath('data.member.status', Member::STATUS_ACTIVE)
            ->assertJsonPath('data.member.status_label', 'Actif')
            ->assertJsonPath('data.verification.result', 'valid_active')
            ->assertJsonPath('data.verification.message', 'Carte authentique. Membre actif.');

        foreach (['phone', 'email', 'address', 'birth_date', 'notes', 'id'] as $field) {
            $response->assertJsonMissingPath('data.member.'.$field);
        }

        $content = (string) $response->getContent();
        $this->assertStringNotContainsString($member->phone, $content);
        $this->assertStringNotContainsString($member->email, $content);
        $this->assertStringNotContainsString($member->address, $content);
        $this->assertStringNotContainsString('1990-01-01', $content);
        $this->assertStringNotContainsString($member->notes, $content);
    }

    public function test_archived_member_is_reported_as_archived_and_never_as_active(): void
    {
        $member = Member::factory()->archived()->create([
            'member_number' => 'MEM-000654',
            'last_name' => 'Kabuya',
            'post_name' => null,
            'first_name' => 'Marie',
        ]);

        $response = $this->getJson($this->verificationUrl($member));

        $response->assertOk()
            ->assertJsonPath('data.card_valid', true)
            ->assertJsonPath('data.member.status', Member::STATUS_ARCHIVED)
            ->assertJsonPath('data.member.status_label', 'Archivé')
            ->assertJsonPath('data.verification.result', 'valid_archived')
            ->assertJsonPath('data.verification.message', 'Carte authentique. Membre archivé.');

        $this->assertStringNotContainsString('Membre actif', (string) $response->getContent());
    }

    public function test_invalid_signature_is_rejected_without_exposing_member_data(): void
    {
        $member = Member::factory()->create([
            'last_name' => 'Kabasele',
            'first_name' => 'Jean',
            'phone' => '+243990000111',
        ]);

        $url = $this->verificationUrl($member);
        $parts = parse_url($url);
        $this->assertIsArray($parts);
        $query = [];
        parse_str((string) ($parts['query'] ?? ''), $query);
        $query['signature'] = str_repeat('0', 64);
        $invalidUrl = $parts['scheme'].'://'.$parts['host'].$parts['path'].'?'.http_build_query($query);

        $response = $this->getJson($invalidUrl);

        $response->assertForbidden()
            ->assertJsonPath('code', 'INVALID_VERIFICATION_SIGNATURE')
            ->assertJsonMissingPath('data');

        $content = (string) $response->getContent();
        $this->assertStringNotContainsString($member->last_name, $content);
        $this->assertStringNotContainsString($member->phone, $content);
    }

    public function test_missing_signature_is_rejected(): void
    {
        $member = Member::factory()->create();

        $this->getJson('/api/v1/public/member-verifications/'.$member->id)
            ->assertForbidden()
            ->assertJsonPath('code', 'INVALID_VERIFICATION_SIGNATURE')
            ->assertJsonMissingPath('data');
    }

    public function test_valid_signature_for_a_missing_member_returns_a_generic_404(): void
    {
        $unknownMember = new Member;
        $unknownMember->id = 999999;

        $response = $this->getJson($this->verificationUrl($unknownMember));

        $response->assertNotFound()
            ->assertJsonPath('code', 'VERIFICATION_MEMBER_NOT_FOUND')
            ->assertJsonMissingPath('data');

        $this->assertStringNotContainsString('999999', (string) $response->getContent());
    }

    public function test_invalid_signature_for_a_missing_member_returns_403_not_404(): void
    {
        $unknownMember = new Member;
        $unknownMember->id = 999999;

        $url = $this->verificationUrl($unknownMember);
        $parts = parse_url($url);
        $this->assertIsArray($parts);
        $query = [];
        parse_str((string) ($parts['query'] ?? ''), $query);
        $query['signature'] = str_repeat('1', 64);
        $invalidUrl = $parts['scheme'].'://'.$parts['host'].$parts['path'].'?'.http_build_query($query);

        $this->getJson($invalidUrl)
            ->assertForbidden()
            ->assertJsonPath('code', 'INVALID_VERIFICATION_SIGNATURE');
    }

    public function test_qr_code_is_generated_and_embedded_in_the_pdf(): void
    {
        $member = Member::factory()->create([
            'member_number' => 'MEM-000777',
            'last_name' => 'Nsimba',
            'post_name' => null,
            'first_name' => 'Jean',
        ]);

        $card = app(MemberCardService::class)->build($member);

        $this->assertStringStartsWith('data:image/png;base64,', $card['verification']['qr']);
        $this->assertSame($this->verificationUrl($member), $card['verification']['url']);

        $encoded = substr($card['verification']['qr'], strlen('data:image/png;base64,'));
        $png = base64_decode($encoded, true);
        $this->assertIsString($png);

        $imageInfo = getimagesizefromstring($png);
        $this->assertIsArray($imageInfo);
        $this->assertSame('image/png', $imageInfo['mime']);
        $this->assertGreaterThan(100, $imageInfo[0]);
        $this->assertGreaterThan(100, $imageInfo[1]);

        $html = view('reports.member-card', ['card' => $card])->render();
        $this->assertStringContainsString('qr-image', $html);
        $this->assertStringContainsString('Scanner pour vérifier', $html);

        $pdf = app(MemberCardPdfRenderer::class)->render($card);
        $this->assertStringStartsWith('%PDF-', $pdf);
        $this->assertStringContainsString('/Subtype /Image', $pdf);
    }

    public function test_verification_url_contains_no_personal_data(): void
    {
        $member = Member::factory()->create([
            'member_number' => 'MEM-000888',
            'last_name' => 'Mukendi',
            'first_name' => 'Jean',
            'phone' => '+243990000222',
            'email' => 'secret@example.test',
            'address' => 'Adresse privée',
            'birth_date' => '1985-05-05',
            'notes' => 'Note privée',
        ]);

        $url = $this->verificationUrl($member);

        foreach ([
            $member->member_number,
            $member->last_name,
            $member->first_name,
            $member->phone,
            $member->email,
            $member->address,
            '1985-05-05',
            $member->notes,
        ] as $sensitiveValue) {
            $this->assertStringNotContainsString($sensitiveValue, $url);
        }
    }

    public function test_localhost_and_private_ip_verification_urls_are_rejected(): void
    {
        $member = Member::factory()->create();

        foreach ([
            'http://localhost:8000',
            'http://127.0.0.1:8000',
            'http://192.168.1.10:8000',
            'https://paroisse.local',
        ] as $invalidUrl) {
            config(['paroisse360.cards.verification_base_url' => $invalidUrl]);

            try {
                app(MemberVerificationUrlService::class)->for($member);
                $this->fail('Une URL locale aurait dû être rejetée : '.$invalidUrl);
            } catch (ApiBusinessException $exception) {
                $this->assertSame('CARD_VERIFICATION_URL_INVALID', $exception->errorCode);
            }
        }
    }

    public function test_public_verification_endpoint_is_rate_limited(): void
    {
        $member = Member::factory()->create();
        $url = $this->verificationUrl($member);

        for ($attempt = 0; $attempt < 30; $attempt++) {
            $this->getJson($url)->assertOk();
        }

        $this->getJson($url)
            ->assertStatus(429)
            ->assertJsonPath('code', 'TOO_MANY_REQUESTS');
    }
}
