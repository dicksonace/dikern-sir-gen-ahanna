<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        $track = DB::table('tracks')->where('slug', 'grade-5-scholarship')->first();
        if (! $track) {
            return;
        }

        $exists = DB::table('subjects')->where('slug', 'grade-5-scholarship')->exists();
        if ($exists) {
            return;
        }

        DB::table('subjects')->insert([
            'name' => 'Grade 5 scholarship',
            'slug' => 'grade-5-scholarship',
            'division' => 'tutor',
            'track_id' => $track->id,
            'icon' => 'school',
            'color' => '#1B4965',
            'created_at' => now(),
            'updated_at' => now(),
        ]);

        if (class_exists(\App\Support\ReadCache::class)) {
            \App\Support\ReadCache::bump('catalog');
            \App\Support\ReadCache::bump('tutors');
        }
    }

    public function down(): void
    {
        DB::table('subjects')->where('slug', 'grade-5-scholarship')->delete();
    }
};
