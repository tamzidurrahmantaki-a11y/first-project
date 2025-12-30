-- Create a table for public profiles using Supabase Auth
create table public.users (
  id uuid references auth.users on delete cascade not null primary key,
  email text unique,
  full_name text,
  avatar_url text,
  subscription_plan text default 'free',
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- Enable Row Level Security (RLS)
alter table public.users enable row level security;

-- Policies for users
create policy "Public profiles are viewable by everyone." on public.users
  for select using (true);

create policy "Users can insert their own profile." on public.users
  for insert with check (auth.uid() = id);

create policy "Users can update own profile." on public.users
  for update using (auth.uid() = id);

-- Create a table for short links
create table public.links (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references public.users(id) on delete cascade not null,
  original_url text not null,
  short_slug text unique not null,
  title text,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- Enable RLS for links
alter table public.links enable row level security;

-- Policies for links
create policy "Users can view their own links." on public.links
  for select using (auth.uid() = user_id);

create policy "Users can create their own links." on public.links
  for insert with check (auth.uid() = user_id);

create policy "Users can update their own links." on public.links
  for update using (auth.uid() = user_id);

create policy "Users can delete their own links." on public.links
  for delete using (auth.uid() = user_id);

-- Create a table for clicks/analytics
create table public.clicks (
  id uuid default gen_random_uuid() primary key,
  link_id uuid references public.links(id) on delete cascade not null,
  country text,
  city text,
  device_type text,
  browser text,
  os text,
  referrer text,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- Enable RLS for clicks
alter table public.clicks enable row level security;

-- Policies for clicks
-- Users should be able to view clicks related to their links
create policy "Users can view clicks for their links." on public.clicks
  for select using (
    exists (
      select 1 from public.links
      where public.links.id = public.clicks.link_id
      and public.links.user_id = auth.uid()
    )
  );

-- Clicks are usually inserted by the system/backend, but if we allow client-side tracking:
-- (Adjust this policy based on how you implement tracking, e.g., via a serverless function)
-- For now, we'll allow public insert to simulate tracking endpoint hitting DB, 
-- ideally this should be restricted to a service_role or specific function.
create policy "Enable insert for tracking." on public.clicks
  for insert with check (true);
