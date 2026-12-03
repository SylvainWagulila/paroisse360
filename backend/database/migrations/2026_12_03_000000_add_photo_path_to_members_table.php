<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Ajoute uniquement le chemin relatif de la photo du fidèle.
     *
     * La colonne est nullable afin de préserver intégralement les membres
     * existants. Aucune donnée binaire n'est stockée en base.
     */
    public function up(): void
    {
        Schema::table('members', function (Blueprint $table) {
            $table->string('photo_path', 255)->nullable()->after('email');
        });
    }

    public function down(): void
    {
        Schema::table('members', function (Blueprint $table) {
            $table->dropColumn('photo_path');
        });
    }
};
