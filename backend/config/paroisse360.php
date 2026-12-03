<?php

return [

    /*
    |--------------------------------------------------------------------------
    | Carte de membre
    |--------------------------------------------------------------------------
    |
    | L'URL publique de vérification est encodée dans le QR code des cartes.
    | Elle doit être une URL réellement accessible depuis un téléphone, sans
    | localhost ni adresse IP locale. Par défaut, APP_URL est utilisée.
    |
    */

    'cards' => [
        'verification_base_url' => env('PAROISSE360_CARD_VERIFICATION_URL') ?: env('APP_URL'),
    ],

];
