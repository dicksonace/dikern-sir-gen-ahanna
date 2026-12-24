<?php

namespace App\Support;

use App\Models\User;

/**
 * Links and join tokens for live class rooms on our Jitsi server.
 * Without JITSI_APP_SECRET (local development) it falls back to meet.jit.si.
 */
class LiveRoom
{
    public static function enabled(): bool
    {
        return filled(config('services.jitsi.secret'));
    }

    public static function serverUrl(): string
    {
        return self::enabled() ? config('services.jitsi.url') : 'https://meet.jit.si';
    }

    /** Jitsi treats room names as lowercase, and the token's room claim must match. */
    public static function roomName(string $room): string
    {
        return strtolower(preg_replace('/[^A-Za-z0-9_-]/', '', $room));
    }

    public static function url(string $room, ?string $token = null): string
    {
        $url = self::serverUrl().'/'.rawurlencode(self::roomName($room));
        if ($token) {
            $url .= '?jwt='.$token;
        }

        // Skip the mobile "open the Jitsi app" page when the link opens in a browser.
        return $url.'#config.deeplinking.disabled=true&config.disableDeepLinking=true&config.prejoinConfig.enabled=false';
    }

    /** A signed pass for one room. The class's tutor joins as moderator. */
    public static function token(User $user, string $room, bool $moderator, int $validMinutes = 360): ?string
    {
        if (! self::enabled()) {
            return null;
        }

        $appId = config('services.jitsi.app_id');
        $now = time();
        $claims = [
            'aud' => $appId,
            'iss' => $appId,
            'sub' => 'meet.jitsi',
            'room' => self::roomName($room),
            'iat' => $now,
            'nbf' => $now - 60,
            'exp' => $now + $validMinutes * 60,
            'context' => [
                'user' => [
                    'id' => (string) $user->id,
                    'name' => $user->name,
                    'moderator' => $moderator,
                ],
            ],
        ];

        $encode = fn (array $part) => rtrim(strtr(base64_encode(json_encode($part, JSON_UNESCAPED_SLASHES)), '+/', '-_'), '=');
        $body = $encode(['alg' => 'HS256', 'typ' => 'JWT']).'.'.$encode($claims);
        $signature = rtrim(strtr(base64_encode(hash_hmac('sha256', $body, config('services.jitsi.secret'), true)), '+/', '-_'), '=');

        return $body.'.'.$signature;
    }
}
