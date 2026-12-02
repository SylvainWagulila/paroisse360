<?php

namespace App\Support;

use Carbon\CarbonImmutable;
use InvalidArgumentException;

/**
 * Période d'un rapport financier.
 *
 * Les dates sont fournies au format `Y-m-d`, interprétées en UTC et incluses
 * dans leur intégralité : début de journée pour `start_date`, fin de journée
 * pour `end_date`. Cette convention est identique à celle du Dashboard.
 */
final class ReportPeriod
{
    /**
     * Durée maximale acceptée pour une période de rapport : 366 jours.
     */
    public const MAX_DAYS = 366;

    private function __construct(
        public readonly CarbonImmutable $start,
        public readonly CarbonImmutable $end,
    ) {}

    /**
     * @param  array<string, mixed>  $data
     */
    public static function fromValidated(array $data): self
    {
        $start = CarbonImmutable::createFromFormat('!Y-m-d', (string) $data['start_date'], 'UTC');
        $end = CarbonImmutable::createFromFormat('!Y-m-d', (string) $data['end_date'], 'UTC');

        if ($start === false || $end === false) {
            throw new InvalidArgumentException('Période de rapport invalide.');
        }

        return new self($start->startOfDay(), $end->endOfDay());
    }

    public function label(): string
    {
        return $this->start->format('d/m/Y').' – '.$this->end->format('d/m/Y');
    }

    /**
     * @return array<string, string>
     */
    public function toArray(): array
    {
        return [
            'start' => $this->start->toDateString(),
            'end' => $this->end->toDateString(),
            'start_at' => $this->start->toIso8601String(),
            'end_at' => $this->end->toIso8601String(),
            'label' => $this->label(),
            'timezone' => 'UTC',
        ];
    }
}
