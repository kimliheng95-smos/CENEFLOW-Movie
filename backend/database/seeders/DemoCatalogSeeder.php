<?php

namespace Database\Seeders;

use App\Models\CinemaBranch;
use App\Models\Genre;
use App\Models\Movie;
use App\Models\Promotion;
use App\Models\Seat;
use App\Models\Showtime;
use App\Models\ShowtimeSeat;
use App\Models\Theater;
use Carbon\Carbon;
use Illuminate\Database\Seeder;

class DemoCatalogSeeder extends Seeder
{
    public function run(): void
    {
        $aeon = CinemaBranch::query()->where('code', 'CF-PP-AEON1')->first();
        $tk = CinemaBranch::query()->where('code', 'CF-PP-TK')->first();
        $olympia = CinemaBranch::query()->where('code', 'CF-PP-OLYMPIA')->first();
        $mega = CinemaBranch::query()->where('code', 'CF-PP-271')->first();
        if (! $aeon || ! $tk) {
            return;
        }

        $theaters = [
            Theater::query()->firstOrCreate(
                ['branch_id' => $aeon->id, 'name' => 'Hall 1 IMAX'],
                ['screen_type' => 'IMAX', 'total_rows' => 6, 'total_cols' => 8, 'is_active' => true]
            ),
            Theater::query()->firstOrCreate(
                ['branch_id' => $aeon->id, 'name' => 'Hall 2 Dolby 3D'],
                ['screen_type' => '3D', 'total_rows' => 6, 'total_cols' => 8, 'is_active' => true]
            ),
            Theater::query()->firstOrCreate(
                ['branch_id' => $aeon->id, 'name' => 'Hall 3 VIP Lounge'],
                ['screen_type' => 'VIP_HALL', 'total_rows' => 4, 'total_cols' => 6, 'is_active' => true]
            ),
            Theater::query()->firstOrCreate(
                ['branch_id' => $tk->id, 'name' => 'Hall 1 Premiere'],
                ['screen_type' => '2D', 'total_rows' => 6, 'total_cols' => 8, 'is_active' => true]
            ),
            Theater::query()->firstOrCreate(
                ['branch_id' => $tk->id, 'name' => 'Hall 2 ScreenX 3D'],
                ['screen_type' => '3D', 'total_rows' => 6, 'total_cols' => 8, 'is_active' => true]
            ),
            Theater::query()->firstOrCreate(
                ['branch_id' => $tk->id, 'name' => 'Hall 3 Regular Hall'],
                ['screen_type' => '2D', 'total_rows' => 6, 'total_cols' => 8, 'is_active' => true]
            ),
        ];

        if ($olympia) {
            $theaters[] = Theater::query()->firstOrCreate(
                ['branch_id' => $olympia->id, 'name' => 'Hall 1 Regular'],
                ['screen_type' => '2D', 'total_rows' => 6, 'total_cols' => 8, 'is_active' => true]
            );
            $theaters[] = Theater::query()->firstOrCreate(
                ['branch_id' => $olympia->id, 'name' => 'Hall 2 Dolby Atmos'],
                ['screen_type' => '3D', 'total_rows' => 6, 'total_cols' => 8, 'is_active' => true]
            );
        }

        if ($mega) {
            $theaters[] = Theater::query()->firstOrCreate(
                ['branch_id' => $mega->id, 'name' => 'Hall 1 IMAX'],
                ['screen_type' => 'IMAX', 'total_rows' => 6, 'total_cols' => 8, 'is_active' => true]
            );
            $theaters[] = Theater::query()->firstOrCreate(
                ['branch_id' => $mega->id, 'name' => 'Hall 2 Regular'],
                ['screen_type' => '2D', 'total_rows' => 6, 'total_cols' => 8, 'is_active' => true]
            );
        }

        $rowLabels = ['A', 'B', 'C', 'D', 'E', 'F'];
        foreach ($theaters as $theater) {
            if (Seat::query()->where('theater_id', $theater->id)->exists()) {
                continue;
            }
            for ($r = 0; $r < $theater->total_rows; $r++) {
                $seatType = match (true) {
                    $theater->screen_type === 'VIP_HALL' && $r === $theater->total_rows - 1 => 'COUPLE',
                    $theater->screen_type === 'VIP_HALL' => 'VIP',
                    $r === $theater->total_rows - 1 => 'COUPLE',
                    $r >= $theater->total_rows - 3 => 'VIP',
                    default => 'STANDARD',
                };
                $multiplier = match ($seatType) {
                    'COUPLE' => 2.00,
                    'VIP' => 1.35,
                    default => 1.00,
                };
                for ($c = 0; $c < $theater->total_cols; $c++) {
                    $num = $c + 1;
                    Seat::query()->create([
                        'theater_id' => $theater->id,
                        'row_label' => $rowLabels[$r],
                        'seat_number' => $num,
                        'seat_code' => $rowLabels[$r].$num,
                        'row_index' => $r,
                        'col_index' => $c,
                        'seat_type' => $seatType,
                        'price_multiplier' => $multiplier,
                        'extra_price_usd' => 0.00,
                        'is_active' => true,
                    ]);
                }
            }
        }

        $genreMap = Genre::query()->pluck('id', 'slug');

        $moviesData = [
            // === NOW SHOWING (12 Real 2025-2026 Trending Blockbusters) ===
            [
                'slug' => 'spider-man-brand-new-day',
                'title' => 'Spider-Man: Brand New Day',
                'title_km' => 'ស្ពាយឌឺមែន៖ ថ្ងៃថ្មីនៃវីរបុរស',
                'description' => 'Peter Parker steps out of the shadows of the multiverse to protect New York from a devastating new criminal syndicate while forging a brand-new life.',
                'duration_minutes' => 148,
                'age_rating' => 'PG-13',
                'language' => 'English',
                'subtitle' => 'Khmer',
                'status' => 'NOW_SHOWING',
                'release_date' => '2026-12-04',
                'poster_url' => 'https://m.media-amazon.com/images/M/MV5BOWNjYWM3NWItOGE0ZS00MWRjLThiZWEtYjc4ZmNmMmU5ZTVmXkEyXkFqcGc@._V1_UX500_.jpg',
                'backdrop_url' => 'https://m.media-amazon.com/images/M/MV5BOWNjYWM3NWItOGE0ZS00MWRjLThiZWEtYjc4ZmNmMmU5ZTVmXkEyXkFqcGc@._V1_UX1000_.jpg',
                'genres' => ['action', 'sci-fi', 'adventure'],
            ],
            [
                'slug' => 'avengers-doomsday',
                'title' => 'Avengers: Doomsday',
                'title_km' => 'អាវេនជឺស៍៖ ថ្ងៃវិនាស',
                'description' => 'Earth\'s Mightiest Heroes reunite across shattered realities as Doctor Doom unleashes an incursion threatening every timeline.',
                'duration_minutes' => 168,
                'age_rating' => 'PG-13',
                'language' => 'English',
                'subtitle' => 'Khmer',
                'status' => 'NOW_SHOWING',
                'release_date' => '2026-12-11',
                'poster_url' => 'https://m.media-amazon.com/images/M/MV5BZmE1ODE1ZTUtNzc4OS00NmFhLTlkMTYtOGE5OThhNTczOGIyXkEyXkFqcGc@._V1_UX500_.jpg',
                'backdrop_url' => 'https://m.media-amazon.com/images/M/MV5BZmE1ODE1ZTUtNzc4OS00NmFhLTlkMTYtOGE5OThhNTczOGIyXkEyXkFqcGc@._V1_UX1000_.jpg',
                'genres' => ['action', 'sci-fi', 'adventure'],
            ],
            [
                'slug' => 'the-odyssey',
                'title' => 'The Odyssey',
                'title_km' => 'មហាដំណើរអូឌីសេ',
                'description' => 'Christopher Nolan\'s mythic action epic chronicling Odysseus\'s perilous ten-year voyage across ancient seas, monsters, and gods.',
                'duration_minutes' => 172,
                'age_rating' => 'R',
                'language' => 'English',
                'subtitle' => 'Khmer',
                'status' => 'NOW_SHOWING',
                'release_date' => '2026-07-17',
                'poster_url' => 'https://m.media-amazon.com/images/M/MV5BNTcyNmJlZmQtNDUwYy00NDBjLTg1NGQtYTY2Y2UxMWM3NmI1XkEyXkFqcGc@._V1_UX500_.jpg',
                'backdrop_url' => 'https://m.media-amazon.com/images/M/MV5BNTcyNmJlZmQtNDUwYy00NDBjLTg1NGQtYTY2Y2UxMWM3NmI1XkEyXkFqcGc@._V1_UX1000_.jpg',
                'genres' => ['action', 'drama', 'adventure'],
            ],
            [
                'slug' => 'avatar-fire-and-ash',
                'title' => 'Avatar: Fire and Ash',
                'title_km' => 'អាវ៉ាតា៖ ភ្លើង និងផេះ',
                'description' => 'Jake Sully and Neytiri encounter the fierce Ash People of Pandora in a visually breathtaking clash of fire, loyalty, and survival.',
                'duration_minutes' => 188,
                'age_rating' => 'PG-13',
                'language' => 'English',
                'subtitle' => 'Khmer',
                'status' => 'NOW_SHOWING',
                'release_date' => '2025-12-19',
                'poster_url' => 'https://m.media-amazon.com/images/M/MV5BZDYxY2I1OGMtN2Y4MS00ZmU1LTgyNDAtODA0MzAyYjI0N2Y2XkEyXkFqcGc@._V1_UX500_.jpg',
                'backdrop_url' => 'https://m.media-amazon.com/images/M/MV5BZDYxY2I1OGMtN2Y4MS00ZmU1LTgyNDAtODA0MzAyYjI0N2Y2XkEyXkFqcGc@._V1_UX1000_.jpg',
                'genres' => ['sci-fi', 'action', 'adventure'],
            ],
            [
                'slug' => 'zootopia-2',
                'title' => 'Zootopia 2',
                'title_km' => 'សួនសត្វមហានគរ ២',
                'description' => 'Detectives Judy Hopps and Nick Wilde go undercover in Marsh Market to crack a mysterious reptile conspiracy shaking Zootopia.',
                'duration_minutes' => 112,
                'age_rating' => 'G',
                'language' => 'English',
                'subtitle' => 'Khmer',
                'status' => 'NOW_SHOWING',
                'release_date' => '2025-11-26',
                'poster_url' => 'https://m.media-amazon.com/images/M/MV5BYjg1Mjc3MjQtMTZjNy00YWVlLWFhMWEtMWI3ZTgxYjJmNmRlXkEyXkFqcGc@._V1_UX500_.jpg',
                'backdrop_url' => 'https://m.media-amazon.com/images/M/MV5BYjg1Mjc3MjQtMTZjNy00YWVlLWFhMWEtMWI3ZTgxYjJmNmRlXkEyXkFqcGc@._V1_UX1000_.jpg',
                'genres' => ['animation', 'comedy', 'adventure'],
            ],
            [
                'slug' => 'toy-story-5',
                'title' => 'Toy Story 5',
                'title_km' => 'រឿងប្រដាប់ក្មេងលេង ៥',
                'description' => 'Woody, Buzz, and Jessie face their toughest rival yet when smart tablets and digital gadgets capture every child\'s attention.',
                'duration_minutes' => 104,
                'age_rating' => 'G',
                'language' => 'English',
                'subtitle' => 'Khmer',
                'status' => 'NOW_SHOWING',
                'release_date' => '2026-06-19',
                'poster_url' => 'https://m.media-amazon.com/images/M/MV5BZTI1YTBiNmEtYWUxZi00YzFkLWIzNjMtMmZjMmY2NzM0ZWMzXkEyXkFqcGc@._V1_UX500_.jpg',
                'backdrop_url' => 'https://m.media-amazon.com/images/M/MV5BZTI1YTBiNmEtYWUxZi00YzFkLWIzNjMtMmZjMmY2NzM0ZWMzXkEyXkFqcGc@._V1_UX1000_.jpg',
                'genres' => ['animation', 'comedy', 'adventure'],
            ],
            [
                'slug' => 'scream-7',
                'title' => 'Scream 7',
                'title_km' => 'សំឡេងស្រែក ៧',
                'description' => 'Sidney Prescott confronts a chilling new Ghostface killer targeting her quiet town and daughter in a relentless meta-slasher nightmare.',
                'duration_minutes' => 118,
                'age_rating' => 'R',
                'language' => 'English',
                'subtitle' => 'Khmer',
                'status' => 'NOW_SHOWING',
                'release_date' => '2026-02-27',
                'poster_url' => 'https://m.media-amazon.com/images/M/MV5BMzk2YzRjYmItNTA5Mi00ODczLTljYzUtOWE1ZDFkODhlZWJlXkEyXkFqcGc@._V1_UX500_.jpg',
                'backdrop_url' => 'https://m.media-amazon.com/images/M/MV5BMzk2YzRjYmItNTA5Mi00ODczLTljYzUtOWE1ZDFkODhlZWJlXkEyXkFqcGc@._V1_UX1000_.jpg',
                'genres' => ['horror', 'thriller'],
            ],
            [
                'slug' => '28-years-later-the-bone-temple',
                'title' => '28 Years Later: The Bone Temple',
                'title_km' => '២៨ ឆ្នាំក្រោយ៖ ប្រាសាទឆ្អឹង',
                'description' => 'Inside a quarantined Britain overrun by evolved Rage-virus survivors, Dr. Kelson makes a discovery that could alter humanity\'s fate.',
                'duration_minutes' => 126,
                'age_rating' => 'R',
                'language' => 'English',
                'subtitle' => 'Khmer',
                'status' => 'NOW_SHOWING',
                'release_date' => '2026-01-16',
                'poster_url' => 'https://m.media-amazon.com/images/M/MV5BZGU2M2Y1YTItMWYxNS00NDYxLThhOTYtNjNhOWUzNjA3MTYwXkEyXkFqcGc@._V1_UX500_.jpg',
                'backdrop_url' => 'https://m.media-amazon.com/images/M/MV5BZGU2M2Y1YTItMWYxNS00NDYxLThhOTYtNjNhOWUzNjA3MTYwXkEyXkFqcGc@._V1_UX1000_.jpg',
                'genres' => ['horror', 'thriller', 'sci-fi'],
            ],
            [
                'slug' => 'the-super-mario-galaxy-movie',
                'title' => 'The Super Mario Galaxy Movie',
                'title_km' => 'ម៉ារីអូ ផ្សងព្រេងក្នុងកាឡាក់ស៊ី',
                'description' => 'Mario, Luigi, Peach, and Rosalina rocket across dazzling star systems to stop Bowser\'s cosmic armada.',
                'duration_minutes' => 102,
                'age_rating' => 'PG',
                'language' => 'English',
                'subtitle' => 'Khmer',
                'status' => 'NOW_SHOWING',
                'release_date' => '2026-04-03',
                'poster_url' => 'https://m.media-amazon.com/images/M/MV5BMGIzMGI4OWYtNzdkMy00MjJlLWJiMDMtZjY1Y2UwMzQ0YzY3XkEyXkFqcGc@._V1_UX500_.jpg',
                'backdrop_url' => 'https://m.media-amazon.com/images/M/MV5BMGIzMGI4OWYtNzdkMy00MjJlLWJiMDMtZjY1Y2UwMzQ0YzY3XkEyXkFqcGc@._V1_UX1000_.jpg',
                'genres' => ['animation', 'comedy', 'adventure'],
            ],
            [
                'slug' => 'michael',
                'title' => 'Michael',
                'title_km' => 'ម៉ៃឃើល៖ រឿងរ៉ាវស្តេចចម្រៀងប៉ុប',
                'description' => 'An intimate, electrifying cinematic portrait of Michael Jackson\'s creative genius, iconic performances, and global legacy.',
                'duration_minutes' => 144,
                'age_rating' => 'PG-13',
                'language' => 'English',
                'subtitle' => 'Khmer',
                'status' => 'NOW_SHOWING',
                'release_date' => '2026-04-24',
                'poster_url' => 'https://m.media-amazon.com/images/M/MV5BNzllNmRlN2EtMDQyOC00ODJjLTg4OWQtZDNmNGU3YzlkNjc1XkEyXkFqcGc@._V1_UX500_.jpg',
                'backdrop_url' => 'https://m.media-amazon.com/images/M/MV5BNzllNmRlN2EtMDQyOC00ODJjLTg4OWQtZDNmNGU3YzlkNjc1XkEyXkFqcGc@._V1_UX1000_.jpg',
                'genres' => ['drama'],
            ],
            [
                'slug' => 'wicked-for-good',
                'title' => 'Wicked: For Good',
                'title_km' => 'មន្តអាគមនៃទឹកដីអូស ភាគ២',
                'description' => 'Elphaba and Glinda face the consequences of their choices as the fate of Oz hangs in the balance in the grand musical finale.',
                'duration_minutes' => 145,
                'age_rating' => 'PG',
                'language' => 'English',
                'subtitle' => 'Khmer',
                'status' => 'NOW_SHOWING',
                'release_date' => '2025-11-21',
                'poster_url' => 'https://m.media-amazon.com/images/M/MV5BNzRhNTE4ZTYtNTM0Mi00MzU3LTk4MTktYWE3MzQ2NTU0MDNlXkEyXkFqcGc@._V1_UX500_.jpg',
                'backdrop_url' => 'https://m.media-amazon.com/images/M/MV5BNzRhNTE4ZTYtNTM0Mi00MzU3LTk4MTktYWE3MzQ2NTU0MDNlXkEyXkFqcGc@._V1_UX1000_.jpg',
                'genres' => ['drama', 'adventure'],
            ],
            [
                'slug' => 'now-you-see-me-now-you-dont',
                'title' => 'Now You See Me: Now You Don\'t',
                'title_km' => 'កំពូលអ្នកលេងសៀកបំបាំងកាយ ៣',
                'description' => 'The Four Horsemen team up with a daring new generation of illusionists to pull off an impossible diamond heist.',
                'duration_minutes' => 121,
                'age_rating' => 'PG-13',
                'language' => 'English',
                'subtitle' => 'Khmer',
                'status' => 'NOW_SHOWING',
                'release_date' => '2025-11-14',
                'poster_url' => 'https://m.media-amazon.com/images/M/MV5BYmZmZDc1Y2EtMmU2MS00NmMzLTllZmYtNjlkODFkNjZlOGE0XkEyXkFqcGc@._V1_UX500_.jpg',
                'backdrop_url' => 'https://m.media-amazon.com/images/M/MV5BYmZmZDc1Y2EtMmU2MS00NmMzLTllZmYtNjlkODFkNjZlOGE0XkEyXkFqcGc@._V1_UX1000_.jpg',
                'genres' => ['thriller', 'comedy', 'action'],
            ],

            // === COMING SOON (6 Major Upcoming Releases) ===
            [
                'slug' => 'dune-part-three',
                'title' => 'Dune: Part Three',
                'title_km' => 'វាលខ្សាច់៖ ភាគ ៣',
                'description' => 'Denis Villeneuve concludes Paul Atreides\'s epic saga twelve years into his reign as Emperor across the universe.',
                'duration_minutes' => 162,
                'age_rating' => 'PG-13',
                'language' => 'English',
                'subtitle' => 'Khmer',
                'status' => 'COMING_SOON',
                'release_date' => '2026-12-18',
                'poster_url' => 'https://m.media-amazon.com/images/M/MV5BNDhiOTAwMjktZDc0ZS00MzVmLWFkNzktOGEzZTdlNzcyNDAxXkEyXkFqcGc@._V1_UX500_.jpg',
                'backdrop_url' => 'https://m.media-amazon.com/images/M/MV5BNDhiOTAwMjktZDc0ZS00MzVmLWFkNzktOGEzZTdlNzcyNDAxXkEyXkFqcGc@._V1_UX1000_.jpg',
                'genres' => ['sci-fi', 'drama', 'adventure'],
            ],
            [
                'slug' => 'supergirl',
                'title' => 'Supergirl',
                'title_km' => 'ស៊ុបភើហ្គើល',
                'description' => 'Kara Zor-El embarks on a gritty cosmic quest for vengeance across alien worlds alongside Krypto the Superdog.',
                'duration_minutes' => 136,
                'age_rating' => 'PG-13',
                'language' => 'English',
                'subtitle' => 'Khmer',
                'status' => 'COMING_SOON',
                'release_date' => '2026-12-26',
                'poster_url' => 'https://m.media-amazon.com/images/M/MV5BNWQzNjU2MDMtNzgxOS00YzcxLWE2YjYtMzY3OTAyOGJlMmQ5XkEyXkFqcGc@._V1_UX500_.jpg',
                'backdrop_url' => 'https://m.media-amazon.com/images/M/MV5BNWQzNjU2MDMtNzgxOS00YzcxLWE2YjYtMzY3OTAyOGJlMmQ5XkEyXkFqcGc@._V1_UX1000_.jpg',
                'genres' => ['action', 'sci-fi', 'adventure'],
            ],
            [
                'slug' => 'moana-live-action',
                'title' => 'Moana (Live-Action)',
                'title_km' => 'ម៉ូអាណា',
                'description' => 'Moana answers the ocean\'s call once again in a breathtaking live-action adaptation of the beloved Polynesian adventure.',
                'duration_minutes' => 118,
                'age_rating' => 'PG',
                'language' => 'English',
                'subtitle' => 'Khmer',
                'status' => 'COMING_SOON',
                'release_date' => '2027-01-08',
                'poster_url' => 'https://m.media-amazon.com/images/M/MV5BMTQ1OTQ2Y2UtMzllNS00ODFiLWFkNGItNGRjOWRlMjIwNTRlXkEyXkFqcGc@._V1_UX500_.jpg',
                'backdrop_url' => 'https://m.media-amazon.com/images/M/MV5BMTQ1OTQ2Y2UtMzllNS00ODFiLWFkNGItNGRjOWRlMjIwNTRlXkEyXkFqcGc@._V1_UX1000_.jpg',
                'genres' => ['adventure', 'comedy', 'drama'],
            ],
            [
                'slug' => 'the-mandalorian-and-grogu',
                'title' => 'Star Wars: The Mandalorian & Grogu',
                'title_km' => 'ម៉ាន់ដាឡូរៀន និង ហ្គ្រោហ្គូ',
                'description' => 'Din Djarin and Grogu leap onto the giant IMAX screen on a high-stakes mission across the Outer Rim.',
                'duration_minutes' => 134,
                'age_rating' => 'PG-13',
                'language' => 'English',
                'subtitle' => 'Khmer',
                'status' => 'COMING_SOON',
                'release_date' => '2027-01-15',
                'poster_url' => 'https://m.media-amazon.com/images/M/MV5BYjRkYzAzNjktZmRhMy00NjRiLWE0OTMtYmRmMTE5NDkzY2NlXkEyXkFqcGc@._V1_UX500_.jpg',
                'backdrop_url' => 'https://m.media-amazon.com/images/M/MV5BYjRkYzAzNjktZmRhMy00NjRiLWE0OTMtYmRmMTE5NDkzY2NlXkEyXkFqcGc@._V1_UX1000_.jpg',
                'genres' => ['sci-fi', 'action', 'adventure'],
            ],
            [
                'slug' => 'mortal-kombat-ii',
                'title' => 'Mortal Kombat II',
                'title_km' => 'ម៉រថល ខំបាត ២',
                'description' => 'Johnny Cage joins Earthrealm\'s champions in the ultimate Outworld tournament against Shao Kahn.',
                'duration_minutes' => 122,
                'age_rating' => 'R',
                'language' => 'English',
                'subtitle' => 'Khmer',
                'status' => 'COMING_SOON',
                'release_date' => '2027-01-22',
                'poster_url' => 'https://m.media-amazon.com/images/M/MV5BYjFiMmI1NDctNzcyMi00ZGU5LWI4MzAtZjRjYzU2MWFmY2ViXkEyXkFqcGc@._V1_UX500_.jpg',
                'backdrop_url' => 'https://m.media-amazon.com/images/M/MV5BYjFiMmI1NDctNzcyMi00ZGU5LWI4MzAtZjRjYzU2MWFmY2ViXkEyXkFqcGc@._V1_UX1000_.jpg',
                'genres' => ['action', 'thriller'],
            ],
            [
                'slug' => 'shrek-5',
                'title' => 'Shrek 5',
                'title_km' => 'ស្រេក ៥',
                'description' => 'Shrek, Fiona, and Donkey return to Far Far Away for an all-new hilarious fairytale family adventure.',
                'duration_minutes' => 105,
                'age_rating' => 'PG',
                'language' => 'English',
                'subtitle' => 'Khmer',
                'status' => 'COMING_SOON',
                'release_date' => '2027-06-30',
                'poster_url' => 'https://m.media-amazon.com/images/M/MV5BNmNkNmRkNDAtOTMzNC00MWYzLWJhNjMtYjNkZTNjODVhOTg2XkEyXkFqcGc@._V1_UX500_.jpg',
                'backdrop_url' => 'https://m.media-amazon.com/images/M/MV5BNmNkNmRkNDAtOTMzNC00MWYzLWJhNjMtYjNkZTNjODVhOTg2XkEyXkFqcGc@._V1_UX1000_.jpg',
                'genres' => ['animation', 'comedy', 'adventure'],
            ],

            // === ENDED (3 Recent Box-Office Hits for Admin Catalog / Archive) ===
            [
                'slug' => 'ne-zha-2',
                'title' => 'Ne Zha 2',
                'title_km' => 'ណាចា ២',
                'description' => 'The record-shattering animated fantasy epic following Ne Zha and Ao Bing against the Dragon Kings.',
                'duration_minutes' => 144,
                'age_rating' => 'PG-13',
                'language' => 'Mandarin',
                'subtitle' => 'Khmer / English',
                'status' => 'ENDED',
                'release_date' => '2025-01-29',
                'poster_url' => 'https://m.media-amazon.com/images/M/MV5BNDBlMWRiZmItN2Q4ZC00NGI3LTk2NjMtMzBlZmVmMmFiNmY5XkEyXkFqcGc@._V1_UX500_.jpg',
                'backdrop_url' => 'https://m.media-amazon.com/images/M/MV5BNDBlMWRiZmItN2Q4ZC00NGI3LTk2NjMtMzBlZmVmMmFiNmY5XkEyXkFqcGc@._V1_UX1000_.jpg',
                'genres' => ['animation', 'action', 'adventure'],
            ],
            [
                'slug' => 'demon-slayer-infinity-castle',
                'title' => 'Demon Slayer: Infinity Castle',
                'title_km' => 'អ្នកប្រមាញ់បិសាច៖ ប្រាសាទអនន្ត',
                'description' => 'Tanjiro and the Hashira plunge into Muzan Kibutsuji\'s shifting fortress for the final showdown.',
                'duration_minutes' => 155,
                'age_rating' => 'R',
                'language' => 'Japanese',
                'subtitle' => 'Khmer / English',
                'status' => 'ENDED',
                'release_date' => '2025-07-18',
                'poster_url' => 'https://m.media-amazon.com/images/M/MV5BOGQ3YWUzYjEtMTJiYy00ZjQ0LWI0YjktYjhiNGVhNGExYTM3XkEyXkFqcGc@._V1_UX500_.jpg',
                'backdrop_url' => 'https://m.media-amazon.com/images/M/MV5BOGQ3YWUzYjEtMTJiYy00ZjQ0LWI0YjktYjhiNGVhNGExYTM3XkEyXkFqcGc@._V1_UX1000_.jpg',
                'genres' => ['animation', 'action', 'drama'],
            ],
            [
                'slug' => 'superman-2025',
                'title' => 'Superman',
                'title_km' => 'ស៊ុបភើមែន',
                'description' => 'Clark Kent reconciles his Kryptonian heritage with his human upbringing in Metropolis.',
                'duration_minutes' => 129,
                'age_rating' => 'PG-13',
                'language' => 'English',
                'subtitle' => 'Khmer',
                'status' => 'ENDED',
                'release_date' => '2025-07-11',
                'poster_url' => 'https://m.media-amazon.com/images/M/MV5BMGNkZWQzMTgtMWVlZC00YTdhLTg4MDktNzBkNTg5YzQwZDFlXkEyXkFqcGc@._V1_UX500_.jpg',
                'backdrop_url' => 'https://m.media-amazon.com/images/M/MV5BMGNkZWQzMTgtMWVlZC00YTdhLTg4MDktNzBkNTg5YzQwZDFlXkEyXkFqcGc@._V1_UX1000_.jpg',
                'genres' => ['action', 'sci-fi', 'adventure'],
            ],
            [
                'slug' => 'the-conjuring-last-rites',
                'title' => 'The Conjuring: Last Rites',
                'title_km' => 'ខ្មោចលង៖ ពិធីចុងក្រោយ',
                'description' => 'Ed and Lorraine Warren face one final terrifying supernatural investigation.',
                'duration_minutes' => 135,
                'age_rating' => 'R',
                'language' => 'English',
                'subtitle' => 'Khmer',
                'status' => 'NOW_SHOWING',
                'release_date' => '2025-09-05',
                'poster_url' => 'https://m.media-amazon.com/images/M/MV5BM2VmMzRkYzgtMzg2ZC00OTFkLTkwMTYtNTMxNjM2YzI1MjgyXkEyXkFqcGc@._V1_UX500_.jpg',
                'backdrop_url' => 'https://m.media-amazon.com/images/M/MV5BM2VmMzRkYzgtMzg2ZC00OTFkLTkwMTYtNTMxNjM2YzI1MjgyXkEyXkFqcGc@._V1_UX1000_.jpg',
                'genres' => ['horror', 'thriller'],
            ],
        ];

        $nowShowingMovies = [];
        foreach ($moviesData as $item) {
            $genreIds = collect($item['genres'])
                ->map(fn ($slug) => $genreMap[$slug] ?? null)
                ->filter()
                ->values()
                ->all();
            unset($item['genres']);

            $movie = Movie::query()->updateOrCreate(['slug' => $item['slug']], $item);
            if ($genreIds !== []) {
                $movie->genres()->sync($genreIds);
            }
            if ($movie->status === 'NOW_SHOWING') {
                $nowShowingMovies[] = $movie;
            }
        }

        // Provision non-overlapping showtimes across the next 3 local Phnom Penh days
        $tz = 'Asia/Phnom_Penh';
        $localBaseDay = Carbon::now($tz)->startOfDay();
        $slotHours = [10, 14, 18, 22];

        foreach ($theaters as $tIdx => $theater) {
            $seats = Seat::query()->where('theater_id', $theater->id)->get();
            $basePrice = match ($theater->screen_type) {
                'IMAX' => 10.00,
                'VIP_HALL' => 12.00,
                '3D' => 8.00,
                default => 6.00,
            };

            for ($dayOffset = 0; $dayOffset < 3; $dayOffset++) {
                foreach ($slotHours as $sIdx => $hour) {
                    $localStart = $localBaseDay->copy()->addDays($dayOffset)->setTime($hour, ($tIdx % 2) * 30);
                    $startsAtUtc = $localStart->copy()->utc();

                    if ($startsAtUtc->lte(now('UTC')->addMinutes(20))) {
                        continue;
                    }

                    $movie = $nowShowingMovies[($tIdx * 4 + $sIdx + $dayOffset) % count($nowShowingMovies)];
                    $endsAtUtc = $startsAtUtc->copy()->addMinutes($movie->duration_minutes + 15);

                    $exists = Showtime::query()
                        ->where('theater_id', $theater->id)
                        ->where('starts_at', $startsAtUtc)
                        ->exists();

                    if ($exists) {
                        continue;
                    }

                    $showtime = Showtime::query()->create([
                        'movie_id' => $movie->id,
                        'theater_id' => $theater->id,
                        'branch_id' => $theater->branch_id,
                        'starts_at' => $startsAtUtc,
                        'ends_at' => $endsAtUtc,
                        'base_price_usd' => $basePrice,
                        'status' => 'ON_SALE',
                    ]);

                    $nowUtc = now('UTC');
                    $rows = $seats->map(function (Seat $s, int $idx) use ($showtime, $basePrice, $nowUtc, $sIdx) {
                        // Mark a couple realistic sample seats BOOKED/BLOCKED on prime evening slots
                        $status = 'AVAILABLE';
                        if ($sIdx === 2 && in_array($s->seat_code, ['C4', 'C5'], true)) {
                            $status = 'BOOKED';
                        } elseif ($s->seat_code === 'A1' && $sIdx === 1) {
                            $status = 'BLOCKED';
                        }

                        return [
                            'showtime_id' => $showtime->id,
                            'seat_id' => $s->id,
                            'seat_type' => $s->seat_type,
                            'price_usd' => round($basePrice * (float) $s->price_multiplier, 2),
                            'status' => $status,
                            'version' => 0,
                            'created_at' => $nowUtc,
                            'updated_at' => $nowUtc,
                        ];
                    })->all();

                    ShowtimeSeat::query()->insert($rows);
                }
            }
        }

        $promos = [
            [
                'code' => 'OPENING10',
                'name' => 'Grand Opening 10% Off',
                'description' => '10% off any CINEFLOW ticket order.',
                'discount_type' => 'PERCENTAGE',
                'discount_value' => 10.00,
                'min_order_usd' => 5.00,
                'max_discount_usd' => 10.00,
                'limit_per_user' => 5,
            ],
            [
                'code' => 'VIP2USD',
                'name' => 'VIP & IMAX $2 Instant Off',
                'description' => '$2 off orders over $12.',
                'discount_type' => 'FIXED_USD',
                'discount_value' => 2.00,
                'min_order_usd' => 12.00,
                'max_discount_usd' => 2.00,
                'limit_per_user' => 3,
            ],
            [
                'code' => 'WEEKEND15',
                'name' => 'Weekend Blockbuster 15% Off',
                'description' => 'Save 15% on trending blockbuster tickets.',
                'discount_type' => 'PERCENTAGE',
                'discount_value' => 15.00,
                'min_order_usd' => 10.00,
                'max_discount_usd' => 8.00,
                'limit_per_user' => 2,
            ],
        ];

        foreach ($promos as $promo) {
            Promotion::query()->updateOrCreate(
                ['code' => $promo['code']],
                array_merge($promo, [
                    'starts_at' => now('UTC')->subDay(),
                    'ends_at' => now('UTC')->addDays(90),
                    'is_active' => true,
                ])
            );
        }
    }
}
