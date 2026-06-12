-- ============================================================
-- PHONEONSITE DATABASE SETUP
-- Paste this whole file into Supabase > SQL Editor > Run
-- ============================================================

-- 1. PRICE LIST TABLE -----------------------------------------
create table if not exists catalog (
  id bigint generated always as identity primary key,
  brand text not null,
  model text not null,
  issue text not null,
  price numeric not null default 0,
  created_at timestamptz default now()
);

-- 2. BOOKINGS TABLE -------------------------------------------
create table if not exists bookings (
  id uuid default gen_random_uuid() primary key,
  booking_code text not null default ('PO-' || upper(substr(md5(random()::text), 1, 6))),
  created_at timestamptz default now(),
  name text not null,
  phone text not null,
  address text not null,
  brand text not null,
  model text not null,
  issue text not null,
  price numeric default 0,
  preferred_date date,
  time_slot text,
  status text not null default 'Received',
  technician text default '',
  notes text default ''
);

-- 3. SECURITY RULES -------------------------------------------
alter table catalog enable row level security;
alter table bookings enable row level security;

-- Anyone can READ the price list (so the website can show prices)
create policy "public read catalog" on catalog
  for select using (true);

-- Only you (logged in admin) can change the price list
create policy "admin write catalog" on catalog
  for all to authenticated using (true) with check (true);

-- Anyone can CREATE a booking (customers booking on the site)
create policy "public create booking" on bookings
  for insert with check (true);

-- Only you (logged in admin) can see and update bookings
create policy "admin read bookings" on bookings
  for select to authenticated using (true);
create policy "admin update bookings" on bookings
  for update to authenticated using (true);
create policy "admin delete bookings" on bookings
  for delete to authenticated using (true);

-- 4. ORDER TRACKING -------------------------------------------
-- Lets a customer check ONLY their own booking using
-- their booking code + phone number together.
create or replace function track_booking(p_code text, p_phone text)
returns table(
  booking_code text, status text, technician text,
  brand text, model text, issue text, price numeric,
  preferred_date date, time_slot text, created_at timestamptz
)
language sql
security definer
set search_path = public
as $$
  select booking_code, status, technician, brand, model, issue,
         price, preferred_date, time_slot, created_at
  from bookings
  where upper(booking_code) = upper(trim(p_code))
    and regexp_replace(phone, '[^0-9]', '', 'g') = regexp_replace(p_phone, '[^0-9]', '', 'g');
$$;

grant execute on function track_booking to anon, authenticated;

-- 5. SAMPLE PRICES (edit later from your admin panel) ---------
insert into catalog (brand, model, issue, price) values
('Apple','iPhone 15 Pro','Screen replacement',18999),
('Apple','iPhone 15 Pro','Battery replacement',6999),
('Apple','iPhone 15 Pro','Back glass',8999),
('Apple','iPhone 14','Screen replacement',12999),
('Apple','iPhone 14','Battery replacement',5499),
('Apple','iPhone 13','Screen replacement',10999),
('Apple','iPhone 13','Battery replacement',4999),
('Samsung','Galaxy S24','Screen replacement',14999),
('Samsung','Galaxy S24','Battery replacement',3999),
('Samsung','Galaxy S23','Screen replacement',12999),
('Samsung','Galaxy A55','Screen replacement',6999),
('Xiaomi','Redmi Note 13','Screen replacement',3999),
('Xiaomi','Redmi Note 13','Battery replacement',1799),
('OnePlus','OnePlus 12','Screen replacement',11999),
('OnePlus','OnePlus 12','Battery replacement',2999),
('Apple','iPhone 15 Pro','Checkup / Diagnosis',399),
('Apple','iPhone 14','Checkup / Diagnosis',399),
('Apple','iPhone 13','Checkup / Diagnosis',399),
('Samsung','Galaxy S24','Checkup / Diagnosis',399),
('Samsung','Galaxy S23','Checkup / Diagnosis',399),
('Samsung','Galaxy A55','Checkup / Diagnosis',399),
('Xiaomi','Redmi Note 13','Checkup / Diagnosis',399),
('OnePlus','OnePlus 12','Checkup / Diagnosis',399),
('Other','Any phone','Checkup / Diagnosis',399),
('Other','Any phone','Screen replacement',399),
('Other','Any phone','Battery replacement',399),
('Other','Any phone','Other / Not sure',399);
