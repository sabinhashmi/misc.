-- ==========================================
-- UNIFIED AVIATION FUEL MARKETPLACE SEED
-- ==========================================
-- Run this AFTER unified_schema.sql.
-- This seed populates airports, supplier HQ records, and supplier branches.
--
-- TEST USER SETUP (manual — cannot be seeded via SQL):
-- Create users in Supabase Auth dashboard or via the app signup flow:
--
--   PILOT TEST USER:
--     Email: pilot@test.avira.com  |  Role: pilot
--     (Sign up via the pilot app)
--
--   SHELL SUPPLIER ADMIN:
--     Email: admin@shell-avira.com  |  Role: supplier_hq
--     hq_id metadata: 44444444-4444-4444-4444-444444444444
--     (Sign up via the supplier app — select "Shell Aviation" from the HQ list)
--
--   TOTAL ENERGIES SUPPLIER ADMIN:
--     Email: admin@totalenergies-avira.com  |  Role: supplier_hq
--     hq_id metadata: 11111111-1111-1111-1111-111111111111
--     (Sign up via the supplier app — select "TotalEnergies Aviation" from the HQ list)
--
-- After signup, each supplier admin's profile ID becomes the owner_profile_id of
-- their respective HQ record, enabling the RLS policies and view scoping.
-- ==========================================

-- 0. EXTENSIONS
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- 1. AIRPORTS
INSERT INTO public.airports (iata_code, icao_code, name, city, country, country_code, latitude, longitude, timezone, terminals)
VALUES
  ('CDG', 'LFPG', 'Charles de Gaulle Airport',               'Paris',     'France',           'FR', 49.009724,  2.547778,  'Europe/Paris',     ARRAY['2A','2B','2C','2D','2E','2F','2G','T3']),
  ('LHR', 'EGLL', 'Heathrow Airport',                        'London',    'United Kingdom',   'GB', 51.477500, -0.461389,  'Europe/London',    ARRAY['T2','T3','T4','T5']),
  ('DXB', 'OMDB', 'Dubai International Airport',             'Dubai',     'United Arab Emirates', 'AE', 25.252778, 55.364444, 'Asia/Dubai',    ARRAY['T1','T2','T3']),
  ('JFK', 'KJFK', 'John F. Kennedy International Airport',   'New York',  'United States',    'US', 40.641300, -73.778100, 'America/New_York', ARRAY['T1','T2','T4','T5','T7','T8']),
  ('FRA', 'EDDF', 'Frankfurt Airport',                       'Frankfurt', 'Germany',          'DE', 50.033333,  8.570556,  'Europe/Berlin',    ARRAY['T1','T2']),
  ('AMS', 'EHAM', 'Amsterdam Airport Schiphol',              'Amsterdam', 'Netherlands',      'NL', 52.308056,  4.764167,  'Europe/Amsterdam', ARRAY['H','M','E','F','G']),
  ('SIN', 'WSSS', 'Singapore Changi Airport',                'Singapore', 'Singapore',        'SG',  1.359167, 103.989444, 'Asia/Singapore',   ARRAY['T1','T2','T3','T4'])
ON CONFLICT (iata_code) DO NOTHING;

-- 2. SUPPLIER HQ (Pre-seeded Company Entities)
-- These records have owner_profile_id = NULL until a supplier admin signs up and links their account.
--
-- DEV ACCESS TOKENS (use these when signing up as an agent in development):
--   TotalEnergies: TOTE-NERG-0001-TEST
--   Shell:         SHEL-AVIA-0001-TEST
--
-- token_expires_at is set far in the future so dev/debug sessions never expire.

-- TotalEnergies Aviation
INSERT INTO public.supplier_hq_profiles (id, company_name, brand_color_primary, brand_color_secondary, logo_url, website, headquarters_city, headquarters_country, registration_number, contact_email, contact_phone, contract_type, access_token, token_expires_at)
VALUES (
  '11111111-1111-1111-1111-111111111111',
  'TotalEnergies Aviation',
  '#FF6B35', '#1A1A2E',
  'https://upload.wikimedia.org/wikipedia/commons/thumb/7/77/TotalEnergies_logo.svg/2560px-TotalEnergies_logo.svg.png',
  'https://totalenergies.com/aviation',
  'Paris', 'France',
  'FR-542051180',
  'sabinhashmi@gmail.com',
  '+33 1 47 44 45 46',
  'enterprise',
  'TOTE-NERG-0001-TEST',
  '2099-12-31 23:59:59+00'
) ON CONFLICT (company_name) DO UPDATE
  SET access_token = EXCLUDED.access_token,
      token_expires_at = EXCLUDED.token_expires_at;

-- Shell Aviation
INSERT INTO public.supplier_hq_profiles (id, company_name, brand_color_primary, brand_color_secondary, logo_url, website, headquarters_city, headquarters_country, registration_number, contact_email, contact_phone, contract_type, access_token, token_expires_at)
VALUES (
  '44444444-4444-4444-4444-444444444444',
  'Shell Aviation',
  '#FBCE07', '#DD1D21',
  'https://upload.wikimedia.org/wikipedia/en/thumb/e/e8/Shell_logo.svg/1200px-Shell_logo.svg.png',
  'https://www.shell.com/aviation',
  'London', 'United Kingdom',
  'UK-1234567',
  'sabinhashmi@gmail.com',
  '+44 20 7934 1234',
  'enterprise',
  'SHEL-AVIA-0001-TEST',
  '2099-12-31 23:59:59+00'
) ON CONFLICT (company_name) DO UPDATE
  SET access_token = EXCLUDED.access_token,
      token_expires_at = EXCLUDED.token_expires_at;

-- 3. SUPPLIERS AT AIRPORT
-- Each row links a supplier HQ to a specific airport terminal with pricing and operating details.

INSERT INTO public.suppliers_at_airport (
  id, supplier_hq_id, airport_iata, branch_name,
  manager_profile_id, available_terminals, fuel_types_available,
  price_per_litre_gbp, minimum_order_litres, maximum_order_litres,
  operating_hours_start, operating_hours_end, turnaround_minutes,
  is_available, rating, notes
)
VALUES
  -- TotalEnergies coverage
  ('22222222-2222-2222-2222-222222222222',
   '11111111-1111-1111-1111-111111111111', 'CDG',
   'TotalEnergies CDG — Terminal 2E',
   NULL, ARRAY['2E','2F','2G'], ARRAY['Jet-A'],
   1.2850, 500, 80000, '05:00', '23:59', 40, TRUE, 4.87,
   'IATA certified. 24/7 ops team available.'),

  ('33333333-3333-3333-3333-333333333333',
   '11111111-1111-1111-1111-111111111111', 'DXB',
   'TotalEnergies DXB — Terminal 3',
   NULL, ARRAY['T3'], ARRAY['Jet-A'],
   1.1500, 2000, 150000, '00:00', '23:59', 35, TRUE, 4.90,
   'Premier fueling services for widebody aircraft.'),

  ('77777777-7777-7777-7777-777777777777',
   '11111111-1111-1111-1111-111111111111', 'AMS',
   'TotalEnergies AMS — Schiphol',
   NULL, ARRAY['H','M'], ARRAY['Jet-A', 'SAF'],
   1.3200, 1000, 100000, '04:00', '23:59', 45, TRUE, 4.85,
   'SAF blends available on request.'),

  -- Shell coverage
  ('55555555-5555-5555-5555-555555555555',
   '44444444-4444-4444-4444-444444444444', 'LHR',
   'Shell Aviation LHR — Terminal 5',
   NULL, ARRAY['T2','T5'], ARRAY['Jet-A'],
   1.4100, 1000, 100000, '04:30', '23:30', 50, TRUE, 4.95,
   'Exclusive SAF provider for LHR T5.'),

  ('66666666-6666-6666-6666-666666666666',
   '44444444-4444-4444-4444-444444444444', 'JFK',
   'Shell Aviation JFK — Terminal 4',
   NULL, ARRAY['T4'], ARRAY['Jet-A'],
   1.3500, 1500, 90000, '00:00', '23:59', 45, TRUE, 4.88,
   '24/7 dispatch available.'),

  ('88888888-8888-8888-8888-888888888888',
   '44444444-4444-4444-4444-444444444444', 'FRA',
   'Shell Aviation FRA — Terminal 1',
   NULL, ARRAY['T1'], ARRAY['Jet-A'],
   1.3750, 1000, 80000, '05:00', '23:00', 40, TRUE, 4.82,
   'Rapid-turnaround service available for narrow-body aircraft.'),

  ('99999999-9999-9999-9999-999999999999',
   '44444444-4444-4444-4444-444444444444', 'SIN',
   'Shell Aviation SIN — Changi T3',
   NULL, ARRAY['T3','T4'], ARRAY['Jet-A'],
   1.2200, 2000, 120000, '00:00', '23:59', 30, TRUE, 4.92,
   'Fastest turnaround in SEA. APEX service available.')

ON CONFLICT (id) DO NOTHING;

-- 4. SUPPLIER AIRPORT FUEL PRICES
-- Mirrors the fuel_types_available arrays in suppliers_at_airport above.
-- Prices match price_per_litre_gbp so both systems are in sync from the start.
INSERT INTO public.supplier_airport_fuel_prices (supplier_airport_id, fuel_type, price_per_litre_gbp)
VALUES
  ('22222222-2222-2222-2222-222222222222', 'Jet-A',      1.2850),
  ('33333333-3333-3333-3333-333333333333', 'Jet-A',      1.1500),
  ('77777777-7777-7777-7777-777777777777', 'Jet-A',      1.3200),
  ('77777777-7777-7777-7777-777777777777', 'SAF',        1.5800),
  ('55555555-5555-5555-5555-555555555555', 'Jet-A',      1.4100),
  ('66666666-6666-6666-6666-666666666666', 'Jet-A',      1.3500),
  ('88888888-8888-8888-8888-888888888888', 'Jet-A',      1.3750),
  ('99999999-9999-9999-9999-999999999999', 'Jet-A',      1.2200)
ON CONFLICT (supplier_airport_id, fuel_type) DO UPDATE
  SET price_per_litre_gbp = EXCLUDED.price_per_litre_gbp,
      updated_at           = NOW();
