-- Run this entire script in Supabase SQL Editor.
-- The recap table is intentionally inaccessible directly; clients use the RPC functions below.
create table if not exists public.recap_rooms (
  id text primary key,
  host_name text,
  guest_name text,
  host_answers jsonb,
  guest_answers jsonb,
  host_photos jsonb not null default '[]'::jsonb,
  guest_photos jsonb not null default '[]'::jsonb,
  host_submitted boolean not null default false,
  guest_submitted boolean not null default false,
  created_at timestamptz not null default now()
);
alter table public.recap_rooms enable row level security;
revoke all on public.recap_rooms from anon, authenticated;

do $$ begin
  if not exists (select 1 from storage.buckets where id = 'recap-photos') then
    insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
    values ('recap-photos','recap-photos',true,8388608,array['image/jpeg','image/png','image/webp','image/gif']);
  end if;
end $$;

-- Anyone with the unguessable room ID can create/read the room status through these functions.
create or replace function public.create_recap_room(p_id text)
returns jsonb language plpgsql security definer set search_path = public as $$
begin
  if length(p_id) < 20 or length(p_id) > 80 then raise exception 'Invalid room ID'; end if;
  insert into public.recap_rooms(id) values (p_id);
  return jsonb_build_object('id',p_id,'host_submitted',false,'guest_submitted',false);
end; $$;

create or replace function public.get_recap_room(p_id text)
returns jsonb language plpgsql security definer set search_path = public as $$
declare r public.recap_rooms%rowtype;
begin
  select * into r from public.recap_rooms where id=p_id;
  if not found then raise exception 'Recap not found'; end if;
  if r.host_submitted and r.guest_submitted then
    return jsonb_build_object('id',r.id,'host_name',r.host_name,'guest_name',r.guest_name,'host_submitted',true,'guest_submitted',true,'host_answers',r.host_answers,'guest_answers',r.guest_answers,'host_photos',r.host_photos,'guest_photos',r.guest_photos);
  end if;
  return jsonb_build_object('id',r.id,'host_name',r.host_name,'guest_name',r.guest_name,'host_submitted',r.host_submitted,'guest_submitted',r.guest_submitted);
end; $$;

create or replace function public.submit_recap(p_id text,p_role text,p_name text,p_answers jsonb,p_photos jsonb)
returns jsonb language plpgsql security definer set search_path = public as $$
declare r public.recap_rooms%rowtype;
begin
  if p_role not in ('host','guest') then raise exception 'Invalid participant'; end if;
  if length(trim(coalesce(p_name,'')))=0 then raise exception 'Please enter a name'; end if;
  select * into r from public.recap_rooms where id=p_id for update;
  if not found then raise exception 'Recap not found'; end if;
  if (p_role='host' and r.host_submitted) or (p_role='guest' and r.guest_submitted) then raise exception 'This participant already submitted'; end if;
  if p_role='host' then
    update public.recap_rooms set host_name=trim(p_name),host_answers=p_answers,host_photos=p_photos,host_submitted=true where id=p_id;
  else
    update public.recap_rooms set guest_name=trim(p_name),guest_answers=p_answers,guest_photos=p_photos,guest_submitted=true where id=p_id;
  end if;
  return public.get_recap_room(p_id);
end; $$;

grant execute on function public.create_recap_room(text) to anon, authenticated;
grant execute on function public.get_recap_room(text) to anon, authenticated;
grant execute on function public.submit_recap(text,text,text,jsonb,jsonb) to anon, authenticated;

-- Public bucket: photos are unlisted URLs; upload path must begin with the room ID.
create policy "recap participants can upload photos" on storage.objects
for insert to anon, authenticated
with check (bucket_id='recap-photos' and (storage.foldername(name))[1] ~ '^[A-Z0-9-]{20,80}$');
-- The bucket is public so direct image URLs work after the reveal. We intentionally do not grant object-listing access.
