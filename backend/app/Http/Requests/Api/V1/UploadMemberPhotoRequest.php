<?php

namespace App\Http\Requests\Api\V1;

use Illuminate\Foundation\Http\FormRequest;

final class UploadMemberPhotoRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, array<int, string>>
     */
    public function rules(): array
    {
        return [
            'photo' => [
                'required',
                'file',
                'image',
                'mimes:jpg,jpeg,png,webp',
                'mimetypes:image/jpeg,image/png,image/webp',
                'max:5120',
            ],
        ];
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'photo.required' => 'Une photo est obligatoire.',
            'photo.file' => 'La photo doit être un fichier valide.',
            'photo.image' => 'Le fichier doit être une image valide.',
            'photo.mimes' => 'La photo doit être au format JPEG, PNG ou WebP.',
            'photo.mimetypes' => 'Le contenu du fichier ne correspond pas à un format image autorisé.',
            'photo.max' => 'La photo ne peut pas dépasser 5 Mo.',
        ];
    }
}
