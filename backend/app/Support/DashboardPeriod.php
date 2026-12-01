<?php

namespace App\Support;

use Carbon\CarbonImmutable;
use InvalidArgumentException;

/**
 * Période de référence du Dashboard.
 *
 * Toutes les bornes sont exprimées en UTC et sont inclusives. Les périodes
 * personnalisées utilisent une date de début au début de journée et une date
 * de fin à la fin de journée lorsque seules des dates (Y-m-d) sont fournies.
 */
final class DashboardPeriod
{
    public const KEY_CURRENT_MONTH = 'current_month';

    public const KEY_PREVIOUS_MONTH = 'previous_month';

    public const KEY_CURRENT_YEAR = 'current_year';

    public const KEY_CUSTOM = 'custom';

    /**
     * @var list<string>
     */
    public const KEYS = [
        self::KEY_CURRENT_MONTH,
        self::KEY_PREVIOUS_MONTH,
        self::KEY_CURRENT_YEAR,
        self::KEY_CUSTOM,
    ];

    /**
     * Durée maximale acceptée pour une période personnalisée : 366 jours.
     */
    public const MAX_CUSTOM_PERIOD_SECONDS = 366 * 86400;

    private function __construct(
        public readonly string $key,
        public readonly CarbonImmutable $start,
        public readonly CarbonImmutable $end,
        public readonly CarbonImmutable $previousStart,
        public readonly CarbonImmutable $previousEnd,
    ) {}

    /**
     * Construit la période à partir des données validées de la requête.
     *
     * @param  array<string, mixed>  $data
     */
    public static function fromValidated(array $data): self
    {
        $now = CarbonImmutable::now('UTC');
        $key = (string) ($data['period'] ?? self::KEY_CURRENT_MONTH);

        return match ($key) {
            self::KEY_PREVIOUS_MONTH => self::forMonth($now->subMonthNoOverflow(), self::KEY_PREVIOUS_MONTH),
            self::KEY_CURRENT_YEAR => self::forYear($now),
            self::KEY_CUSTOM => self::custom(
                start: self::parseStart((string) $data['start_date']),
                end: self::parseEnd((string) $data['end_date']),
            ),
            self::KEY_CURRENT_MONTH => self::forMonth($now, self::KEY_CURRENT_MONTH),
            default => throw new InvalidArgumentException('Période du Dashboard invalide.'),
        };
    }

    public static function parseStart(string $value): CarbonImmutable
    {
        if (preg_match('/^\d{4}-\d{2}-\d{2}$/', trim($value)) === 1) {
            return CarbonImmutable::createFromFormat('!Y-m-d', trim($value), 'UTC')->startOfDay();
        }

        return CarbonImmutable::parse($value)->utc();
    }

    public static function parseEnd(string $value): CarbonImmutable
    {
        if (preg_match('/^\d{4}-\d{2}-\d{2}$/', trim($value)) === 1) {
            return CarbonImmutable::createFromFormat('!Y-m-d', trim($value), 'UTC')->endOfDay();
        }

        return CarbonImmutable::parse($value)->utc();
    }

    private static function forMonth(CarbonImmutable $month, string $key): self
    {
        $start = $month->startOfMonth();
        $end = $month->endOfMonth();
        $previousMonth = $start->subMonthNoOverflow();

        return new self(
            key: $key,
            start: $start,
            end: $end,
            previousStart: $previousMonth->startOfMonth(),
            previousEnd: $previousMonth->endOfMonth(),
        );
    }

    private static function forYear(CarbonImmutable $year): self
    {
        $start = $year->startOfYear();
        $end = $year->endOfYear();
        $previousYear = $start->subYear();

        return new self(
            key: self::KEY_CURRENT_YEAR,
            start: $start,
            end: $end,
            previousStart: $previousYear->startOfYear(),
            previousEnd: $previousYear->endOfYear(),
        );
    }

    private static function custom(CarbonImmutable $start, CarbonImmutable $end): self
    {
        $durationInSeconds = (int) round($start->diffInSeconds($end));
        $previousEnd = $start->subSecond();

        return new self(
            key: self::KEY_CUSTOM,
            start: $start,
            end: $end,
            previousStart: $previousEnd->subSeconds($durationInSeconds),
            previousEnd: $previousEnd,
        );
    }

    /**
     * @return array<string, mixed>
     */
    public function toArray(): array
    {
        return [
            'key' => $this->key,
            'start' => $this->start->toIso8601String(),
            'end' => $this->end->toIso8601String(),
            'previous' => [
                'start' => $this->previousStart->toIso8601String(),
                'end' => $this->previousEnd->toIso8601String(),
            ],
            'timezone' => 'UTC',
        ];
    }

    /**
     * Retourne les libellés chronologiques des points d'une série temporelle.
     *
     * @return list<string>
     */
    public function bucketKeys(string $groupBy): array
    {
        $keys = [];

        if ($groupBy === 'day') {
            $cursor = $this->start->startOfDay();
            $last = $this->end->startOfDay();

            while ($cursor->lessThanOrEqualTo($last)) {
                $keys[] = $cursor->format('Y-m-d');
                $cursor = $cursor->addDay();
            }

            return $keys;
        }

        if ($groupBy === 'year') {
            $cursor = $this->start->startOfYear();
            $last = $this->end->startOfYear();

            while ($cursor->lessThanOrEqualTo($last)) {
                $keys[] = $cursor->format('Y');
                $cursor = $cursor->addYear();
            }

            return $keys;
        }

        $cursor = $this->start->startOfMonth();
        $last = $this->end->startOfMonth();

        while ($cursor->lessThanOrEqualTo($last)) {
            $keys[] = $cursor->format('Y-m');
            $cursor = $cursor->addMonthNoOverflow();
        }

        return $keys;
    }
}
