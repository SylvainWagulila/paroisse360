<?php

namespace App\Services;

use App\Models\Member;
use App\Models\ParishSetting;

/**
 * Prépare la réponse publique minimale de vérification d'une carte.
 *
 * Seules les informations nécessaires à l'authentification visuelle de la
 * carte sont exposées : nom complet, numéro de membre, paroisse et statut.
 * Aucune coordonnée personnelle n'est retournée.
 */
final class MemberVerificationService
{
    /**
     * @return array<string, mixed>
     */
    public function verify(Member $member): array
    {
        $isActive = $member->status === Member::STATUS_ACTIVE;

        return [
            'card_valid' => true,
            'member' => [
                'full_name' => $this->fullName($member),
                'member_number' => $member->member_number,
                'parish_name' => $this->parishName(),
                'status' => $isActive ? Member::STATUS_ACTIVE : Member::STATUS_ARCHIVED,
                'status_label' => $isActive ? 'Actif' : 'Archivé',
            ],
            'verification' => [
                'result' => $isActive ? 'valid_active' : 'valid_archived',
                'message' => $isActive
                    ? 'Carte authentique. Membre actif.'
                    : 'Carte authentique. Membre archivé.',
            ],
        ];
    }

    private function fullName(Member $member): string
    {
        $fullName = trim(collect([
            $member->last_name,
            $member->post_name,
            $member->first_name,
        ])->filter(fn (?string $part): bool => $part !== null && trim($part) !== '')
            ->implode(' '));

        return $fullName !== '' ? $fullName : 'Nom non renseigné';
    }

    private function parishName(): string
    {
        $parishName = ParishSetting::query()->orderBy('id')->value('parish_name');

        if (is_string($parishName) && trim($parishName) !== '') {
            return $parishName;
        }

        return (string) config('app.name', 'Paroisse360');
    }
}
