-- ============================================================
-- E-Ibadah - Skema Pangkalan Data Supabase (PostgreSQL)
-- Jalankan skrip ini dalam Supabase SQL editor sebelum
-- menyambungkan aplikasi Flutter.
-- ============================================================

create extension if not exists "pgcrypto";

-- ------------------------------------------------------------
-- Akaun pengguna (admin & pelajar)
-- ------------------------------------------------------------
create table if not exists app_users (
  id uuid primary key default gen_random_uuid(),
  username text unique not null,
  password_hash text not null,
  full_name text not null,
  role text not null check (role in ('admin', 'student')),
  class_name text,
  created_at timestamptz not null default now()
);

-- ------------------------------------------------------------
-- Topik pembelajaran (Wudhuk / Solat / Doa)
-- ------------------------------------------------------------
create table if not exists topics (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  category text not null check (category in ('wudhuk', 'solat', 'doa')),
  description text not null default '',
  steps text[] not null default '{}',
  video_title text,
  audio_title text,
  created_at timestamptz not null default now()
);

-- ------------------------------------------------------------
-- Kuiz
-- ------------------------------------------------------------
create table if not exists quizzes (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  topic_id uuid not null references topics(id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists quiz_questions (
  id uuid primary key default gen_random_uuid(),
  quiz_id uuid not null references quizzes(id) on delete cascade,
  question text not null,
  question_image_path text,
  question_type text not null default 'multiple_choice'
    check (question_type in ('multiple_choice', 'drag_drop', 'jigsaw')),
  correct_answer text not null default '',
  options text[] not null,
  option_image_paths text[] not null default array[]::text[],
  correct_index int not null,
  position int not null default 0
);

alter table quiz_questions
  add column if not exists question_image_path text;
alter table quiz_questions
  add column if not exists option_image_paths text[] not null default array[]::text[];
alter table quiz_questions
  add column if not exists question_type text not null default 'multiple_choice';
alter table quiz_questions
  add column if not exists correct_answer text not null default '';

-- ------------------------------------------------------------
-- Contoh kuiz interaktif (dijalankan sekali; selamat diulang)
-- ------------------------------------------------------------
do $$
declare
  sample_topic_id uuid;
  sample_quiz_id uuid;
begin
  select id into sample_topic_id
  from topics
  where lower(title) in ('wudhuk', 'wuduk', 'wudhu')
     or title = 'Wudhuk'
  order by created_at
  limit 1;

  if sample_topic_id is null then
    select id into sample_topic_id
    from topics
    where title = 'Contoh Interaktif'
       and category = 'wudhuk'
    order by created_at
    limit 1;

    if sample_topic_id is null then
      insert into topics (title, category, description)
      values (
        'Wudhuk',
        'wudhuk',
        'Topik pembelajaran wudhuk.'
      )
      returning id into sample_topic_id;
    else
      update topics
      set title = 'Wudhuk',
          category = 'wudhuk',
          description = 'Topik pembelajaran wudhuk.'
      where id = sample_topic_id;
    end if;
  end if;

  update quizzes
  set topic_id = sample_topic_id
  where title = 'Contoh: Jigsaw & Susun Perkataan'
    and topic_id in (
      select id
      from topics
      where title = 'Contoh Interaktif'
         and category = 'wudhuk'
    );

  select id into sample_quiz_id
  from quizzes
  where title = 'Contoh: Jigsaw & Susun Perkataan'
    and topic_id = sample_topic_id
  limit 1;

  if sample_quiz_id is null then
    insert into quizzes (title, topic_id)
    values ('Contoh: Jigsaw & Susun Perkataan', sample_topic_id)
    returning id into sample_quiz_id;

    insert into quiz_questions (
      quiz_id,
      question,
      question_type,
      correct_answer,
      options,
      correct_index,
      position
    )
    values
      (
        sample_quiz_id,
        'Lengkapkan perkataan: Amalan bersuci sebelum solat ialah ______.',
        'jigsaw',
        'wuduk',
        array[]::text[],
        0,
        0
      ),
      (
        sample_quiz_id,
        'Susun perkataan ini supaya menjadi arahan yang betul.',
        'drag_drop',
        'Mulakan solat dengan niat',
        array[]::text[],
        0,
        1
      );
  end if;
end $$;

-- ------------------------------------------------------------
-- Tatacara Solat dan kuiz interaktif
-- Dijalankan sekali; selamat diulang dan mengemas kini kandungan
-- ------------------------------------------------------------
do $$
declare
  tatacara_topic_id uuid;
  tatacara_quiz_id uuid;
begin
  select id into tatacara_topic_id
  from topics
  where lower(title) = 'tatacara solat'
  limit 1;

  if tatacara_topic_id is null then
    insert into topics (title, category, description, steps)
    values (
      'Tatacara Solat',
      'solat',
      'Tatacara solat merangkumi urutan amalan yang dimulakan dengan niat di dalam hati, berdiri tegak menghadap kiblat bagi yang berkemampuan, kemudian takbiratul ihram dengan mengangkat kedua-dua tangan dan mengucapkan Allahu Akbar. Selepas itu, baca doa Iftitah dan surah pilihan, khususnya Surah Al-Fatihah. Kemudian rukuk dengan meletakkan tangan di atas lutut, membongkokkan badan, meluruskan belakang dan membaca tasbih rukuk sebanyak sekurang-kurangnya sekali. Bangun dari rukuk dalam keadaan iktidal, luruskan badan dan membaca doa iktidal. Seterusnya sujud dengan menyentuh dahi, hidung, kedua-dua tapak tangan, lutut dan hujung jari kaki ke lantai. Bacaan tasbih sujud dilakukan sekurang-kurangnya sekali. Bangun duduk antara dua sujud dan baca doa duduk, kemudian sujud kali kedua. Untuk setiap rakaat, ulangi pergerakan berdiri, rukuk, iktidal dan dua kali sujud mengikut jumlah rakaat solat. Pada rakaat terakhir, duduk tahiyyat akhir dan baca Tahiyyat Akhir, selawat ke atas Nabi Muhammad SAW serta doa, kemudian tamatkan solat dengan memalingkan muka ke kanan dan mengucapkan salam, diikuti ke kiri dengan salam sekali lagi.',
      array[
        'Berdiri tegak menghadap kiblat dan berniat di dalam hati.',
        'Takbiratul ihram: mengangkat kedua-dua tangan dan mengucapkan Allahu Akbar.',
        'Letakkan tangan di dada, baca doa Iftitah, Surah Al-Fatihah dan surah pilihan.',
        'Rukuk: membongkok dengan tenang, tangan di lutut, belakang lurus dan membaca tasbih rukuk.',
        'Iktidal: bangun dari rukuk, luruskan badan dan membaca doa iktidal.',
        'Sujud: sujud dengan dahi, hidung, kedua-dua tapak tangan, lutut dan hujung jari kaki menyentuh lantai.',
        'Duduk antara dua sujud dan baca doa, kemudian lakukan sujud kali kedua.',
        'Ulang pergerakan mengikut bilangan rakaat solat.',
        'Pada rakaat terakhir, duduk tahiyyat akhir dan baca tahiyyat, selawat serta doa.',
        'Tamatkan solat dengan memberi salam ke kanan dan ke kiri.'
      ]::text[]
    )
    returning id into tatacara_topic_id;
  else
    update topics
    set category = 'solat',
        description = 'Tatacara solat merangkumi urutan amalan yang dimulakan dengan niat di dalam hati, berdiri tegak menghadap kiblat bagi yang berkemampuan, kemudian takbiratul ihram dengan mengangkat kedua-dua tangan dan mengucapkan Allahu Akbar. Selepas itu, baca doa Iftitah dan surah pilihan, khususnya Surah Al-Fatihah. Kemudian rukuk dengan meletakkan tangan di atas lutut, membongkokkan badan, meluruskan belakang dan membaca tasbih rukuk sebanyak sekurang-kurangnya sekali. Bangun dari rukuk dalam keadaan iktidal, luruskan badan dan membaca doa iktidal. Seterusnya sujud dengan menyentuh dahi, hidung, kedua-dua tapak tangan, lutut dan hujung jari kaki ke lantai. Bacaan tasbih sujud dilakukan sekurang-kurangnya sekali. Bangun duduk antara dua sujud dan baca doa duduk, kemudian sujud kali kedua. Untuk setiap rakaat, ulangi pergerakan berdiri, rukuk, iktidal dan dua kali sujud mengikut jumlah rakaat solat. Pada rakaat terakhir, duduk tahiyyat akhir dan baca Tahiyyat Akhir, selawat ke atas Nabi Muhammad SAW serta doa, kemudian tamatkan solat dengan memalingkan muka ke kanan dan mengucapkan salam, diikuti ke kiri dengan salam sekali lagi.',
        steps = array[
          'Berdiri tegak menghadap kiblat dan berniat di dalam hati.',
          'Takbiratul ihram: mengangkat kedua-dua tangan dan mengucapkan Allahu Akbar.',
          'Letakkan tangan di dada, baca doa Iftitah, Surah Al-Fatihah dan surah pilihan.',
          'Rukuk: membongkok dengan tenang, tangan di lutut, belakang lurus dan membaca tasbih rukuk.',
          'Iktidal: bangun dari rukuk, luruskan badan dan membaca doa iktidal.',
          'Sujud: sujud dengan dahi, hidung, kedua-dua tapak tangan, lutut dan hujung jari kaki menyentuh lantai.',
          'Duduk antara dua sujud dan baca doa, kemudian lakukan sujud kali kedua.',
          'Ulang pergerakan mengikut bilangan rakaat solat.',
          'Pada rakaat terakhir, duduk tahiyyat akhir dan baca tahiyyat, selawat serta doa.',
          'Tamatkan solat dengan memberi salam ke kanan dan ke kiri.'
        ]::text[]
    where id = tatacara_topic_id;
  end if;

  select id into tatacara_quiz_id
  from quizzes
  where title = 'Kuiz: Tatacara Solat'
    and topic_id = tatacara_topic_id
  limit 1;

  if tatacara_quiz_id is null then
    insert into quizzes (title, topic_id)
    values ('Kuiz: Tatacara Solat', tatacara_topic_id)
    returning id into tatacara_quiz_id;

    insert into quiz_questions (
      quiz_id,
      question,
      question_type,
      correct_answer,
      options,
      correct_index,
      position
    )
    values
      (
        tatacara_quiz_id,
        'Apakah perbuatan pertama selepas berdiri dalam solat?',
        'multiple_choice',
        'Takbiratul ihram',
        array['Baca Tahiyyat', 'Takbiratul ihram', 'Rukuk', 'Sujud']::text[],
        1,
        0
      ),
      (
        tatacara_quiz_id,
        'Surah apakah yang wajib dibaca dalam setiap rakaat?',
        'multiple_choice',
        'Surah Al-Fatihah',
        array['Surah Al-Ikhlas', 'Surah Al-Fatihah', 'Surah Al-Kafirun', 'Surah An-Nas']::text[],
        1,
        1
      ),
      (
        tatacara_quiz_id,
        'Susun urutan pergerakan solat yang betul.',
        'drag_drop',
        'Takbiratul ihram, rukuk, sujud',
        array['Takbiratul ihram', 'Rukuk', 'Sujud']::text[],
        0,
        2
      ),
      (
        tatacara_quiz_id,
        'Pada waktu rukuk, bahagian badan yang perlu lurus adalah...',
        'multiple_choice',
        'Belakang',
        array['Lengan', 'Belakang', 'Leher', 'Pinggang']::text[],
        1,
        3
      ),
      (
        tatacara_quiz_id,
        'Berapa kali sujud dilakukan dalam satu rakaat?',
        'multiple_choice',
        'Dua kali',
        array['Sekali', 'Dua kali', 'Tiga kali', 'Empat kali']::text[],
        1,
        4
      ),
      (
        tatacara_quiz_id,
        'Lengkapkan perkataan: Pergerakan bangun dari rukuk disebut ______.',
        'jigsaw',
        'iktidal',
        array[]::text[],
        0,
        5
      ),
      (
        tatacara_quiz_id,
        'Apakah bacaan atau amalan yang dilakukan semasa duduk antara dua sujud?',
        'multiple_choice',
        'Duduk sebentar dan membaca doa',
        array[
          'Duduk sebentar dan membaca doa',
          'Melakukan takbiratul ihram',
          'Membaca Surah Al-Fatihah',
          'Memberi salam'
        ]::text[],
        0,
        6
      ),
      (
        tatacara_quiz_id,
        'Apakah amalan terakhir dalam solat?',
        'multiple_choice',
        'Memberi salam',
        array['Rukuk', 'Sujud', 'Memberi salam', 'Iktidal']::text[],
        2,
        7
      );
  end if;
end $$;

insert into storage.buckets (id, name, public, allowed_mime_types)
values (
  'quiz-images',
  'quiz-images',
  true,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
set public = excluded.public,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Allow anon quiz image uploads" on storage.objects;
create policy "Allow anon quiz image uploads"
on storage.objects for insert to anon
with check (bucket_id = 'quiz-images');

-- ------------------------------------------------------------
-- Multimedia (video / animasi)
-- ------------------------------------------------------------
create table if not exists multimedia (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text not null default '',
  file_name text not null,
  topic_id uuid references topics(id) on delete set null,
  created_at timestamptz not null default now()
);

-- ------------------------------------------------------------
-- Supabase Storage untuk video multimedia
-- Polisi anon ini untuk demo sahaja kerana aplikasi menggunakan
-- log masuk tersendiri, bukan Supabase Auth.
-- ------------------------------------------------------------
insert into storage.buckets (id, name, public, allowed_mime_types)
values ('multimedia', 'multimedia', true, array['video/mp4'])
on conflict (id) do update
set public = excluded.public,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Allow anon multimedia uploads" on storage.objects;
create policy "Allow anon multimedia uploads"
on storage.objects for insert to anon
with check (bucket_id = 'multimedia');

drop policy if exists "Allow anon multimedia cleanup" on storage.objects;
create policy "Allow anon multimedia cleanup"
on storage.objects for delete to anon
using (bucket_id = 'multimedia');

-- ------------------------------------------------------------
-- Audio (bacaan doa)
-- ------------------------------------------------------------
create table if not exists audios (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  transcript text not null default '',
  file_name text not null,
  created_at timestamptz not null default now()
);

-- ------------------------------------------------------------
-- Pengumuman
-- ------------------------------------------------------------
create table if not exists announcements (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  message text not null,
  created_at timestamptz not null default now()
);

-- ------------------------------------------------------------
-- Keputusan kuiz pelajar
-- ------------------------------------------------------------
create table if not exists quiz_results (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references app_users(id) on delete cascade,
  quiz_id uuid not null references quizzes(id) on delete cascade,
  score int not null,
  total int not null,
  created_at timestamptz not null default now()
);

-- ------------------------------------------------------------
-- Kemajuan bahan pembelajaran pelajar
-- ------------------------------------------------------------
create table if not exists topic_progress (
  student_id uuid not null references app_users(id) on delete cascade,
  topic_id uuid not null references topics(id) on delete cascade,
  opened_at timestamptz not null default now(),
  primary key (student_id, topic_id)
);

-- ------------------------------------------------------------
-- Akaun admin permulaan (kata laluan: admin123)
-- Tukar kata laluan ini selepas log masuk kali pertama.
-- Hash di bawah ialah SHA-256 bagi "admin123".
-- ------------------------------------------------------------
insert into app_users (username, password_hash, full_name, role)
values (
  'admin',
  '240be518fabd2724ddb6f04eeb1da5967448d7e831c08c8fa822809f74c720a9',
  'Admin E-Ibadah',
  'admin'
)
on conflict (username) do nothing;

-- ------------------------------------------------------------
-- Row Level Security
-- Nota: Untuk kemudahan pembangunan, RLS dimatikan supaya
-- aplikasi (anon key) boleh baca/tulis terus. Untuk PENGELUARAN,
-- aktifkan RLS dan tulis polisi yang sesuai (contohnya, hanya
-- pengguna admin boleh menulis ke jadual pengurusan kandungan).
-- ------------------------------------------------------------
alter table app_users disable row level security;
alter table topics disable row level security;
alter table quizzes disable row level security;
alter table quiz_questions disable row level security;
alter table multimedia disable row level security;
alter table audios disable row level security;
alter table announcements disable row level security;
alter table quiz_results disable row level security;
alter table topic_progress disable row level security;
