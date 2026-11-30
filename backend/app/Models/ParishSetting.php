<?php

namespace App\Models;

use Database\Factories\ParishSettingFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class ParishSetting extends Model
{
    /** @use HasFactory<ParishSettingFactory> */
    use HasFactory;

    protected $fillable = [
        'parish_name',
        'logo_path',
        'address',
        'phone',
        'email',
        'timezone',
        'default_currency_id',
    ];

    public function defaultCurrency(): BelongsTo
    {
        return $this->belongsTo(Currency::class, 'default_currency_id');
    }
}
