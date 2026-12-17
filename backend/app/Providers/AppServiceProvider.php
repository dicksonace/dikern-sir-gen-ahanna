<?php

namespace App\Providers;

use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\URL;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        //
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        // Hostinger SMTP rate-limits the shared IPv6. Bind sockets to IPv4.
        if (! $this->app->runningUnitTests()) {
            stream_context_set_default([
                'socket' => ['bindto' => '0.0.0.0:0'],
            ]);
        }

        if ($this->app->environment('production')) {
            URL::forceScheme('https');
            if ($root = config('app.url')) {
                URL::forceRootUrl($root);
            }
        }

        RateLimiter::for('account-mail', function () {
            return Limit::perMinute(6)->by('smtp');
        });

        if ($this->app->runningInConsole()) {
            return;
        }

        $this->app->terminating(function () {
            if (config('queue.default') !== 'database' || ! Schema::hasTable('jobs')) {
                return;
            }
            if (DB::table('jobs')->count() === 0) {
                return;
            }
            if (! Cache::add('queue-drain', 1, 20)) {
                return;
            }

            Artisan::call('queue:work', [
                '--stop-when-empty' => true,
                '--max-jobs' => 1,
                '--tries' => 8,
                '--timeout' => 25,
            ]);
        });
    }
}
