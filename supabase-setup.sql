-- Cube Run online leaderboard.
-- Paste this whole file into Supabase > SQL Editor > New query, then press Run.

create table if not exists public.scores (
  player_id  uuid primary key,
  name       text not null check (char_length(name) between 1 and 16),
  score      integer not null check (score between 0 and 1000000),
  updated_at timestamptz not null default now()
);

alter table public.scores enable row level security;

drop policy if exists "Anyone can read scores" on public.scores;
create policy "Anyone can read scores" on public.scores for select using (true);
grant select on public.scores to anon;

-- Players can only save scores through this function. It keeps each player's best.
create or replace function public.submit_score(p_player uuid, p_name text, p_score integer)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  final_score integer;
begin
  insert into scores (player_id, name, score)
  values (p_player, left(btrim(p_name), 16), p_score)
  on conflict (player_id) do update
    set name = excluded.name,
        score = greatest(scores.score, excluded.score),
        updated_at = now()
  returning score into final_score;

  return (select count(*) + 1 from scores where score > final_score);
end;
$$;

revoke all on function public.submit_score(uuid, text, integer) from public;
grant execute on function public.submit_score(uuid, text, integer) to anon;
