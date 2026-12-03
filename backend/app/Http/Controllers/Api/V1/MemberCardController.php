<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\ActivityLog;
use App\Models\Member;
use App\Reporting\MemberCardPdfRenderer;
use App\Services\MemberCardService;
use Illuminate\Http\Request;
use Illuminate\Http\Response;

final class MemberCardController extends Controller
{
    public function __construct(
        private readonly MemberCardService $cardService,
        private readonly MemberCardPdfRenderer $renderer,
    ) {}

    /**
     * Génère et retourne la carte d'identification PDF d'un membre existant.
     */
    public function download(Request $request, Member $member): Response
    {
        $user = $request->user();
        $card = $this->cardService->build($member);
        $pdf = $this->renderer->render($card);
        $filename = $this->filename($member);

        ActivityLog::query()->create([
            'user_id' => $user->id,
            'action' => 'member.card.generated',
            'subject_type' => Member::class,
            'subject_id' => $member->id,
            'before' => null,
            'after' => null,
            'metadata' => [
                'member_number' => $member->member_number,
                'filename' => $filename,
            ],
            'ip_address' => $request->ip(),
        ]);

        return response()->make($pdf, 200, [
            'Content-Type' => 'application/pdf',
            'Content-Disposition' => 'attachment; filename="'.$filename.'"',
            'Content-Length' => (string) strlen($pdf),
            'Cache-Control' => 'no-store, no-cache, must-revalidate, private',
            'Pragma' => 'no-cache',
            'X-Content-Type-Options' => 'nosniff',
        ]);
    }

    private function filename(Member $member): string
    {
        $number = preg_replace('/[^A-Za-z0-9_-]/', '', (string) $member->member_number);

        if ($number === null || $number === '') {
            $number = 'membre-'.$member->id;
        }

        return 'carte-membre_'.$number.'.pdf';
    }
}
