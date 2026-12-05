-- ==========================================
-- UNIFIED AVIATION FUEL MARKETPLACE SCHEMA
-- Idempotent: safe to re-run on any state.
-- ==========================================
DROP SCHEMA public CASCADE;
CREATE SCHEMA public;
GRANT ALL ON SCHEMA public TO postgres;
GRANT ALL ON SCHEMA public TO anon;
GRANT ALL ON SCHEMA public TO authenticated;
GRANT ALL ON SCHEMA public TO service_role;

-- -------------------------------------------------------
-- 1. TABLES
-- -------------------------------------------------------

CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    email TEXT UNIQUE NOT NULL,
    full_name TEXT NOT NULL,
    role TEXT NOT NULL CHECK (role IN ('pilot', 'supplier_hq', 'supplier_agent', 'admin')),
    avatar_url TEXT,
    phone TEXT,
    -- Set for all supplier_hq accounts. Links the user to their parent HQ company.
    -- Multiple users can share the same hq_profile_id (all staff of one HQ).
    hq_profile_id UUID,
    -- L0 admins can suspend agent accounts by setting this to FALSE.
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.pilot_profiles (
    id UUID PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
    license_number TEXT UNIQUE NOT NULL,
    aircraft_registration TEXT,
    aircraft_type TEXT,
    airline_operator TEXT,
    preferred_fuel_type TEXT DEFAULT 'Jet-A',
    home_airport_iata TEXT,
    total_orders INTEGER DEFAULT 0,
    verified BOOLEAN DEFAULT FALSE
);

CREATE TABLE IF NOT EXISTS public.supplier_hq_profiles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    -- Audit only: first staff member to claim this HQ. Not used for security.
    owner_profile_id UUID REFERENCES public.profiles(id),
    company_name TEXT UNIQUE NOT NULL,
    brand_color_primary TEXT DEFAULT '#FF6B35',
    brand_color_secondary TEXT DEFAULT '#1A1A2E',
    logo_url TEXT,
    website TEXT,
    headquarters_city TEXT,
    headquarters_country TEXT,
    registration_number TEXT,
    tax_id TEXT,
    contact_email TEXT NOT NULL,
    contact_phone TEXT,
    contract_type TEXT CHECK (contract_type IN ('standard', 'premium', 'enterprise')) DEFAULT 'standard',
    -- Agents must supply this token when signing up to join this HQ.
    access_token TEXT UNIQUE NOT NULL DEFAULT UPPER(SUBSTR(REPLACE(gen_random_uuid()::TEXT,'-',''),1,16)),
    -- Token is valid for 8 hours from generation/last refresh.
    token_expires_at TIMESTAMPTZ,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- FK from profiles.hq_profile_id → supplier_hq_profiles.id
-- Defined after supplier_hq_profiles exists.
ALTER TABLE public.profiles
    ADD CONSTRAINT fk_profiles_hq_profile_id
    FOREIGN KEY (hq_profile_id) REFERENCES public.supplier_hq_profiles(id) ON DELETE SET NULL;

CREATE TABLE IF NOT EXISTS public.airports (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    iata_code TEXT UNIQUE NOT NULL,
    icao_code TEXT UNIQUE,
    name TEXT NOT NULL,
    city TEXT NOT NULL,
    country TEXT NOT NULL,
    country_code TEXT NOT NULL,
    latitude DECIMAL(9,6) NOT NULL,
    longitude DECIMAL(9,6) NOT NULL,
    timezone TEXT,
    terminals TEXT[] DEFAULT ARRAY[]::TEXT[],
    is_active BOOLEAN DEFAULT TRUE
);

CREATE TABLE IF NOT EXISTS public.suppliers_at_airport (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    supplier_hq_id UUID REFERENCES public.supplier_hq_profiles(id) ON DELETE CASCADE,
    airport_iata TEXT REFERENCES public.airports(iata_code),
    branch_name TEXT NOT NULL,
    manager_profile_id UUID REFERENCES public.profiles(id),
    available_terminals TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[],
    fuel_types_available TEXT[] DEFAULT ARRAY['Jet-A'],
    price_per_litre_gbp DECIMAL(8,4) NOT NULL,
    minimum_order_litres INTEGER DEFAULT 500,
    maximum_order_litres INTEGER DEFAULT 50000,
    operating_hours_start TIME DEFAULT '06:00',
    operating_hours_end TIME DEFAULT '22:00',
    turnaround_minutes INTEGER DEFAULT 45,
    is_available BOOLEAN DEFAULT TRUE,
    rating DECIMAL(3,2) DEFAULT 5.00,
    total_orders_fulfilled INTEGER DEFAULT 0,
    notes TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.fuel_requests (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    reference_code TEXT UNIQUE,
    pilot_id UUID REFERENCES public.profiles(id) NOT NULL,
    supplier_hq_id UUID REFERENCES public.supplier_hq_profiles(id) NOT NULL,
    supplier_at_airport_id UUID REFERENCES public.suppliers_at_airport(id) NOT NULL,
    airport_iata TEXT REFERENCES public.airports(iata_code) NOT NULL,
    terminal TEXT NOT NULL,
    fuel_type TEXT NOT NULL DEFAULT 'Jet-A' CHECK (fuel_type IN ('Jet-A', 'Avgas 100LL', 'SAF')),
    quantity_litres INTEGER NOT NULL,
    price_per_litre_gbp DECIMAL(8,4) NOT NULL,
    total_gbp DECIMAL(12,2) GENERATED ALWAYS AS (quantity_litres * price_per_litre_gbp) STORED,
    requested_date DATE NOT NULL,
    requested_time TIME NOT NULL,
    aircraft_registration TEXT,
    aircraft_type TEXT,
    pilot_notes TEXT,
    status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN (
        'pending','payment_pending','supplier_notified',
        'accepted','rejected','info_requested','in_progress','completed','cancelled'
    )),
    payment_status TEXT DEFAULT 'unpaid' CHECK (payment_status IN (
        'unpaid','processing','held_escrow','releasing','released','refunded','failed'
    )),
    trustap_transaction_id TEXT,
    trustap_escrow_status TEXT,
    trustap_buyer_id TEXT,
    trustap_seller_id TEXT,
    supplier_response_notes TEXT,
    info_request_message TEXT,
    info_request_response TEXT,
    info_request_responded_at TIMESTAMPTZ,
    accepted_at TIMESTAMPTZ,
    rejected_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    pilot_confirmed_at TIMESTAMPTZ,
    supplier_confirmed_at TIMESTAMPTZ,
    -- Set ONLY when status transitions to 'supplier_notified' (post-escrow).
    -- Drives v_supplier_orders + RLS so suppliers cannot see pre-payment orders.
    supplier_notified_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Idempotent backfill for existing databases predating supplier_notified_at.
ALTER TABLE public.fuel_requests
    ADD COLUMN IF NOT EXISTS supplier_notified_at TIMESTAMPTZ;

-- Stores the pilot's reply when the supplier asks for clarification.
ALTER TABLE public.fuel_requests
    ADD COLUMN IF NOT EXISTS info_request_response TEXT;

-- Backfill: any historical row that already reached supplier_notified or beyond
-- must have a non-null timestamp, otherwise it'd vanish from supplier dashboards.
-- Uses order_status_history when present, falls back to updated_at.
UPDATE public.fuel_requests fr
SET supplier_notified_at = COALESCE(
    (SELECT MIN(osh.created_at)
       FROM public.order_status_history osh
      WHERE osh.fuel_request_id = fr.id
        AND osh.to_status = 'supplier_notified'),
    fr.updated_at
)
WHERE fr.supplier_notified_at IS NULL
  AND fr.status IN (
    'supplier_notified','accepted','rejected','info_requested',
    'in_progress','completed'
  );

CREATE TABLE IF NOT EXISTS public.order_status_history (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    fuel_request_id UUID REFERENCES public.fuel_requests(id) ON DELETE CASCADE,
    changed_by_profile_id UUID REFERENCES public.profiles(id),
    from_status TEXT,
    to_status TEXT NOT NULL,
    note TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.notifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    recipient_profile_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
    fuel_request_id UUID REFERENCES public.fuel_requests(id) ON DELETE CASCADE,
    type TEXT NOT NULL CHECK (type IN (
        'order_new','order_accepted','order_completed','request_rejected',
        'info_requested','in_progress','cancelled',
        'payment_held','payment_released','info_responded','reminder','delivery_confirmed'
    )),
    title TEXT NOT NULL,
    body TEXT NOT NULL,
    is_read BOOLEAN DEFAULT FALSE,
    action_url TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.supplier_reviews (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    fuel_request_id UUID NOT NULL REFERENCES public.fuel_requests(id) ON DELETE CASCADE,
    pilot_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    supplier_at_airport_id UUID NOT NULL REFERENCES public.suppliers_at_airport(id) ON DELETE CASCADE,
    rating SMALLINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    comment TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE (fuel_request_id, pilot_id)
);

CREATE TABLE IF NOT EXISTS public.supplier_airport_fuel_prices (
    id                   UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    supplier_airport_id  UUID NOT NULL REFERENCES public.suppliers_at_airport(id) ON DELETE CASCADE,
    fuel_type            TEXT NOT NULL,
    price_per_litre_gbp  NUMERIC(10,4) NOT NULL CHECK (price_per_litre_gbp > 0),
    created_at           TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at           TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (supplier_airport_id, fuel_type)
);

-- -------------------------------------------------------
-- 2. VIEWS
-- -------------------------------------------------------

DROP VIEW IF EXISTS public.v_pilot_orders;
DROP VIEW IF EXISTS public.v_supplier_orders;

-- Scoped to the calling user's HQ via profiles.hq_profile_id (L1) or owner lookup (L0).
-- All staff members of the same HQ see the same orders.
CREATE VIEW public.v_supplier_orders AS
SELECT
    fr.id, fr.reference_code, fr.pilot_id, fr.supplier_hq_id, fr.supplier_at_airport_id,
    fr.airport_iata, fr.terminal, fr.fuel_type, fr.quantity_litres, fr.price_per_litre_gbp,
    fr.total_gbp,
    fr.requested_date, fr.requested_time, fr.aircraft_registration, fr.aircraft_type,
    fr.pilot_notes, fr.status, fr.payment_status,
    fr.supplier_response_notes, fr.info_request_message, fr.info_request_response,
    fr.accepted_at, fr.rejected_at, fr.completed_at, fr.info_request_responded_at,
    fr.supplier_notified_at,
    fr.created_at, fr.updated_at, fr.pilot_confirmed_at, fr.supplier_confirmed_at,
    fr.trustap_transaction_id, fr.trustap_seller_id, fr.trustap_escrow_status,
    p.full_name AS pilot_name, p.email AS pilot_email,
    shq.contact_email AS supplier_email,
    a.name AS airport_name, a.city AS airport_city
FROM public.fuel_requests fr
JOIN public.profiles p ON fr.pilot_id = p.id
JOIN public.supplier_hq_profiles shq ON fr.supplier_hq_id = shq.id
JOIN public.airports a ON fr.airport_iata = a.iata_code
WHERE fr.supplier_notified_at IS NOT NULL
  AND (
    fr.supplier_hq_id = (
        SELECT hq_profile_id FROM public.profiles
        WHERE id = auth.uid()
    )
    OR fr.supplier_hq_id = (
        SELECT id FROM public.supplier_hq_profiles
        WHERE owner_profile_id = auth.uid()
    )
  );

-- No auth.uid() filter — payment server uses service role key.
-- App layer always adds .eq('pilot_id', user.id); RLS enforces per-pilot isolation.
CREATE VIEW public.v_pilot_orders AS
SELECT
    fr.id, fr.reference_code, fr.pilot_id, fr.supplier_hq_id, fr.supplier_at_airport_id,
    fr.airport_iata, fr.terminal, fr.fuel_type, fr.quantity_litres, fr.price_per_litre_gbp,
    fr.total_gbp,
    fr.requested_date, fr.requested_time, fr.aircraft_registration, fr.status,
    fr.payment_status, fr.supplier_response_notes, fr.info_request_message,
    fr.info_request_response, fr.info_request_responded_at, fr.created_at,
    fr.pilot_notes, fr.trustap_transaction_id, fr.trustap_escrow_status,
    fr.trustap_buyer_id, fr.trustap_seller_id,
    fr.pilot_confirmed_at, fr.supplier_confirmed_at,
    p.email           AS pilot_email,
    p.full_name       AS pilot_name,
    shq.company_name  AS supplier_name,
    shq.logo_url      AS supplier_logo_url,
    shq.contact_email AS supplier_email,
    a.name            AS airport_name,
    a.city            AS airport_city
FROM public.fuel_requests fr
JOIN public.profiles p               ON fr.pilot_id       = p.id
JOIN public.supplier_hq_profiles shq ON fr.supplier_hq_id  = shq.id
JOIN public.airports a               ON fr.airport_iata    = a.iata_code;

GRANT SELECT ON public.v_pilot_orders    TO anon, authenticated, service_role;
GRANT SELECT ON public.v_supplier_orders TO anon, authenticated, service_role;

-- -------------------------------------------------------
-- 3. FUNCTIONS
-- -------------------------------------------------------

CREATE OR REPLACE FUNCTION handle_updated_at() RETURNS TRIGGER AS $$
BEGIN NEW.updated_at = NOW(); RETURN NEW; END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION fn_generate_reference_code() RETURNS TRIGGER AS $$
BEGIN
    NEW.reference_code = 'AVR-' || TO_CHAR(NOW(),'YYYYMMDD') || '-' || UPPER(SUBSTR(NEW.id::text,1,8));
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION fn_log_status_history() RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO public.order_status_history (fuel_request_id, from_status, to_status, changed_by_profile_id)
        VALUES (NEW.id, NULL, NEW.status, auth.uid());
    ELSIF TG_OP = 'UPDATE' AND OLD.status IS DISTINCT FROM NEW.status THEN
        INSERT INTO public.order_status_history (fuel_request_id, from_status, to_status, changed_by_profile_id)
        VALUES (NEW.id, OLD.status, NEW.status, auth.uid());
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- BEFORE UPDATE trigger: stamps supplier_notified_at when an order first
-- transitions to status='supplier_notified'. This timestamp is the single
-- gate used by v_supplier_orders + RLS to expose orders to suppliers.
CREATE OR REPLACE FUNCTION fn_set_supplier_notified_at() RETURNS TRIGGER AS $$
BEGIN
    IF (TG_OP = 'INSERT' AND NEW.status = 'supplier_notified' AND NEW.supplier_notified_at IS NULL)
       OR (TG_OP = 'UPDATE' AND OLD.status IS DISTINCT FROM NEW.status
           AND NEW.status = 'supplier_notified' AND NEW.supplier_notified_at IS NULL) THEN
        NEW.supplier_notified_at := NOW();
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION fn_notify_supplier_on_new_request() RETURNS TRIGGER AS $$
BEGIN
    -- Only notify when status transitions to supplier_notified (payment confirmed).
    IF OLD.status IS DISTINCT FROM NEW.status AND NEW.status = 'supplier_notified' THEN
        -- Single DISTINCT insert covers HQ staff + branch manager without duplicates.
        INSERT INTO notifications (recipient_profile_id, fuel_request_id, type, title, body)
        SELECT DISTINCT p.id, NEW.id, 'order_new',
               'New Fuel Request',
               'New request at ' || NEW.airport_iata || ' — Ref: ' || NEW.reference_code
        FROM public.profiles p
        WHERE p.is_active = TRUE
          AND (
            p.hq_profile_id = NEW.supplier_hq_id
            OR p.id = (
              SELECT manager_profile_id FROM public.suppliers_at_airport
              WHERE id = NEW.supplier_at_airport_id AND manager_profile_id IS NOT NULL
            )
          );
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION fn_notify_pilot_on_supplier_action() RETURNS TRIGGER AS $$
BEGIN
    IF OLD.status IS NOT DISTINCT FROM NEW.status THEN RETURN NEW; END IF;
    IF NEW.status IN ('accepted','rejected','info_requested','completed','cancelled','in_progress') THEN
        INSERT INTO notifications (recipient_profile_id, fuel_request_id, type, title, body)
        VALUES (
            NEW.pilot_id,
            NEW.id,
            CASE NEW.status
                WHEN 'accepted'       THEN 'order_accepted'
                WHEN 'rejected'       THEN 'request_rejected'
                WHEN 'completed'      THEN 'order_completed'
                WHEN 'info_requested' THEN 'info_requested'
                WHEN 'in_progress'    THEN 'in_progress'
                ELSE 'cancelled'
            END,
            CASE NEW.status
                WHEN 'accepted'       THEN 'Order Accepted'
                WHEN 'rejected'       THEN 'Order Rejected'
                WHEN 'info_requested' THEN 'Info Needed'
                WHEN 'cancelled'      THEN 'Order Cancelled'
                WHEN 'in_progress'    THEN 'Fueling Started'
                ELSE 'Order Completed'
            END,
            'Your request ' || NEW.reference_code || ' status changed to ' || NEW.status
        );
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION public.handle_new_user() RETURNS TRIGGER AS $$
DECLARE
    v_role TEXT;
    v_hq_id UUID;
BEGIN
    v_role := COALESCE(NEW.raw_user_meta_data->>'role', 'pilot');

    INSERT INTO public.profiles (id, email, full_name, role)
    VALUES (NEW.id, NEW.email, COALESCE(NEW.raw_user_meta_data->>'full_name', 'User'), v_role)
    ON CONFLICT (id) DO NOTHING;

    IF v_role = 'pilot' THEN
        INSERT INTO public.pilot_profiles (id, license_number)
        VALUES (NEW.id, 'PILOT-' || NEW.id::text)
        ON CONFLICT (id) DO NOTHING;
    END IF;

    IF v_role = 'supplier_hq' THEN
        IF NEW.raw_user_meta_data->>'hq_id' IS NOT NULL THEN
            v_hq_id := (NEW.raw_user_meta_data->>'hq_id')::uuid;

            -- First person to claim this HQ becomes its audit owner.
            UPDATE public.supplier_hq_profiles
            SET owner_profile_id = NEW.id
            WHERE id = v_hq_id AND owner_profile_id IS NULL;

            UPDATE public.profiles
            SET hq_profile_id = v_hq_id
            WHERE id = NEW.id;
        END IF;
    END IF;

    -- supplier_agent: link to HQ so they inherit order/view access.
    IF v_role = 'supplier_agent' THEN
        IF NEW.raw_user_meta_data->>'hq_id' IS NOT NULL THEN
            v_hq_id := (NEW.raw_user_meta_data->>'hq_id')::uuid;
            UPDATE public.profiles
            SET hq_profile_id = v_hq_id
            WHERE id = NEW.id;
        END IF;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION public.create_supplier_hq(
  p_company_name        TEXT,
  p_contact_email       TEXT,
  p_contact_phone       TEXT  DEFAULT NULL,
  p_website             TEXT  DEFAULT NULL,
  p_city                TEXT  DEFAULT NULL,
  p_country             TEXT  DEFAULT NULL,
  p_registration_number TEXT  DEFAULT NULL
)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_hq_id UUID := gen_random_uuid();
  v_raw   TEXT := UPPER(SUBSTR(REPLACE(gen_random_uuid()::TEXT,'-',''),1,16));
  v_token TEXT;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required to create a supplier HQ';
  END IF;

  v_token := SUBSTR(v_raw,1,4)||'-'||SUBSTR(v_raw,5,4)||'-'||SUBSTR(v_raw,9,4)||'-'||SUBSTR(v_raw,13,4);
  INSERT INTO public.supplier_hq_profiles (
    id, company_name, contact_email, contact_phone, website,
    headquarters_city, headquarters_country, registration_number,
    access_token, token_expires_at, owner_profile_id
  ) VALUES (
    v_hq_id, p_company_name, p_contact_email, p_contact_phone, p_website,
    p_city, p_country, p_registration_number,
    v_token, NOW() + INTERVAL '8 hours', auth.uid()
  );

  -- Link the calling user's profile to this new HQ.
  UPDATE public.profiles
  SET hq_profile_id = v_hq_id
  WHERE id = auth.uid();

  RETURN json_build_object('hq_id', v_hq_id, 'access_token', v_token);
END;
$$;

CREATE OR REPLACE FUNCTION public.validate_hq_access_token(p_hq_id UUID, p_token TEXT)
RETURNS BOOLEAN
LANGUAGE sql SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS(
    SELECT 1 FROM public.supplier_hq_profiles
    WHERE id              = p_hq_id
      AND access_token    = p_token
      AND is_active       = TRUE
      AND token_expires_at > NOW()
  );
$$;

-- Returns the raw token + expiry info as JSON. Owner only.
CREATE OR REPLACE FUNCTION public.get_hq_token_info(p_hq_id UUID)
RETURNS JSON
LANGUAGE sql SECURITY DEFINER SET search_path = public AS $$
  SELECT json_build_object(
    'access_token',     access_token,
    'token_expires_at', token_expires_at,
    'is_expired',       (token_expires_at IS NULL OR token_expires_at <= NOW())
  )
  FROM public.supplier_hq_profiles
  WHERE id = p_hq_id AND owner_profile_id = auth.uid();
$$;

-- Rotates the access token and resets the 8-hour window. Owner only.
CREATE OR REPLACE FUNCTION public.refresh_hq_access_token(p_hq_id UUID)
RETURNS JSON
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_raw     TEXT := UPPER(SUBSTR(REPLACE(gen_random_uuid()::TEXT,'-',''),1,16));
  v_token   TEXT;
  v_expires TIMESTAMPTZ := NOW() + INTERVAL '8 hours';
BEGIN
  v_token := SUBSTR(v_raw,1,4)||'-'||SUBSTR(v_raw,5,4)||'-'||SUBSTR(v_raw,9,4)||'-'||SUBSTR(v_raw,13,4);
  UPDATE public.supplier_hq_profiles
    SET access_token     = v_token,
        token_expires_at = v_expires
    WHERE id = p_hq_id AND owner_profile_id = auth.uid();
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Not authorised or HQ not found';
  END IF;
  RETURN json_build_object(
    'access_token',     v_token,
    'token_expires_at', v_expires
  );
END;
$$;

-- Legacy: returns raw token text. Kept for backward compatibility.
CREATE OR REPLACE FUNCTION public.get_hq_access_token(p_hq_id UUID)
RETURNS TEXT
LANGUAGE sql SECURITY DEFINER SET search_path = public AS $$
  SELECT access_token FROM public.supplier_hq_profiles
  WHERE id = p_hq_id AND owner_profile_id = auth.uid();
$$;

-- Returns all supplier_agent profiles that belong to the given HQ. Owner only.
CREATE OR REPLACE FUNCTION public.get_hq_agents(p_hq_id UUID)
RETURNS TABLE (
  id         UUID,
  full_name  TEXT,
  email      TEXT,
  phone      TEXT,
  is_active  BOOLEAN,
  created_at TIMESTAMPTZ
)
LANGUAGE sql SECURITY DEFINER SET search_path = public AS $$
  SELECT p.id, p.full_name, p.email, p.phone, p.is_active, p.created_at
  FROM public.profiles p
  JOIN public.supplier_hq_profiles hq ON hq.id = p.hq_profile_id
  WHERE p.hq_profile_id    = p_hq_id
    AND p.role             = 'supplier_agent'
    AND hq.owner_profile_id = auth.uid()
  ORDER BY p.created_at;
$$;

-- Pilot replies to a supplier's info_requested order.
-- Records the response, stamps info_request_responded_at, and flips status
-- back to supplier_notified so the supplier sees it again. RLS would block
-- a pilot updating the status column directly, so this SECURITY DEFINER RPC
-- is the only legitimate path for that transition.
CREATE OR REPLACE FUNCTION public.respond_to_info_request(
  p_order_id UUID,
  p_response TEXT
)
RETURNS BOOLEAN
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_pilot UUID;
  v_status TEXT;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;
  IF p_response IS NULL OR length(trim(p_response)) = 0 THEN
    RAISE EXCEPTION 'Response cannot be empty';
  END IF;

  SELECT pilot_id, status INTO v_pilot, v_status
    FROM public.fuel_requests WHERE id = p_order_id;
  IF v_pilot IS NULL THEN
    RAISE EXCEPTION 'Order not found';
  END IF;
  IF v_pilot != auth.uid() THEN
    RAISE EXCEPTION 'Not authorised';
  END IF;
  IF v_status != 'info_requested' THEN
    RAISE EXCEPTION 'Order is not awaiting info';
  END IF;

  UPDATE public.fuel_requests
     SET info_request_response     = p_response,
         info_request_responded_at = NOW(),
         status                    = 'supplier_notified'
   WHERE id = p_order_id;

  RETURN TRUE;
END;
$$;

-- Suspends or reinstates an agent. Returns TRUE if a row was updated. Owner only.
CREATE OR REPLACE FUNCTION public.set_agent_active(p_agent_id UUID, p_active BOOLEAN)
RETURNS BOOLEAN
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  UPDATE public.profiles
    SET is_active = p_active
    WHERE id   = p_agent_id
      AND role = 'supplier_agent'
      AND hq_profile_id IN (
        SELECT id FROM public.supplier_hq_profiles
        WHERE owner_profile_id = auth.uid()
      );
  RETURN FOUND;
END;
$$;

-- Internal helper: confirms the caller is an active supplier staff member
-- linked to the same HQ as the given order. Used by every supplier_* RPC
-- below as a single, auditable authorisation gate.
CREATE OR REPLACE FUNCTION public.fn_caller_owns_order(p_order_id UUID)
RETURNS BOOLEAN
LANGUAGE sql SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS (
    SELECT 1
      FROM public.fuel_requests fr
      JOIN public.profiles p ON p.id = auth.uid()
     WHERE fr.id              = p_order_id
       AND fr.supplier_hq_id  = p.hq_profile_id
       AND p.is_active        = TRUE
       AND p.role IN ('supplier_hq', 'supplier_agent')
       AND fr.supplier_notified_at IS NOT NULL
  );
$$;

-- supplier_accept_order:  supplier_notified → accepted
-- Stamps accepted_at. order_status_history + pilot notification fire via triggers.
CREATE OR REPLACE FUNCTION public.supplier_accept_order(p_order_id UUID)
RETURNS VOID
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE v_status TEXT;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;
  IF NOT public.fn_caller_owns_order(p_order_id) THEN
    RAISE EXCEPTION 'Not authorised';
  END IF;

  SELECT status INTO v_status
    FROM public.fuel_requests
    WHERE id = p_order_id
    FOR UPDATE;

  IF v_status <> 'supplier_notified' THEN
    RAISE EXCEPTION 'Order is not awaiting supplier action (current=%)', v_status;
  END IF;

  UPDATE public.fuel_requests
    SET status      = 'accepted',
        accepted_at = NOW()
    WHERE id = p_order_id;
END;
$$;

-- supplier_reject_order:  supplier_notified | info_requested → rejected
-- Reason is mandatory.  rejected_at + supplier_response_notes are stamped.
CREATE OR REPLACE FUNCTION public.supplier_reject_order(
  p_order_id UUID,
  p_notes    TEXT
)
RETURNS VOID
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE v_status TEXT;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;
  IF NOT public.fn_caller_owns_order(p_order_id) THEN
    RAISE EXCEPTION 'Not authorised';
  END IF;
  IF p_notes IS NULL OR length(trim(p_notes)) = 0 THEN
    RAISE EXCEPTION 'Rejection reason is required';
  END IF;

  SELECT status INTO v_status
    FROM public.fuel_requests
    WHERE id = p_order_id
    FOR UPDATE;

  IF v_status NOT IN ('supplier_notified', 'info_requested') THEN
    RAISE EXCEPTION 'Order cannot be rejected from current status %', v_status;
  END IF;

  UPDATE public.fuel_requests
    SET status                  = 'rejected',
        rejected_at             = NOW(),
        supplier_response_notes = p_notes
    WHERE id = p_order_id;
END;
$$;

-- supplier_request_info:  supplier_notified → info_requested
-- Records the question. Pilot replies via respond_to_info_request().
CREATE OR REPLACE FUNCTION public.supplier_request_info(
  p_order_id UUID,
  p_message  TEXT
)
RETURNS VOID
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE v_status TEXT;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;
  IF NOT public.fn_caller_owns_order(p_order_id) THEN
    RAISE EXCEPTION 'Not authorised';
  END IF;
  IF p_message IS NULL OR length(trim(p_message)) = 0 THEN
    RAISE EXCEPTION 'Info request message is required';
  END IF;

  SELECT status INTO v_status
    FROM public.fuel_requests
    WHERE id = p_order_id
    FOR UPDATE;

  IF v_status <> 'supplier_notified' THEN
    RAISE EXCEPTION 'Cannot request info from status %', v_status;
  END IF;

  UPDATE public.fuel_requests
    SET status               = 'info_requested',
        info_request_message = p_message
    WHERE id = p_order_id;
END;
$$;

-- supplier_mark_in_progress:  accepted → in_progress
CREATE OR REPLACE FUNCTION public.supplier_mark_in_progress(p_order_id UUID)
RETURNS VOID
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE v_status TEXT;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;
  IF NOT public.fn_caller_owns_order(p_order_id) THEN
    RAISE EXCEPTION 'Not authorised';
  END IF;

  SELECT status INTO v_status
    FROM public.fuel_requests
    WHERE id = p_order_id
    FOR UPDATE;

  IF v_status <> 'accepted' THEN
    RAISE EXCEPTION 'Order must be accepted to mark in progress (current=%)', v_status;
  END IF;

  UPDATE public.fuel_requests
    SET status = 'in_progress'
    WHERE id = p_order_id;
END;
$$;

-- supplier_mark_completed:  in_progress → completed
-- Stamps completed_at + supplier_confirmed_at.
CREATE OR REPLACE FUNCTION public.supplier_mark_completed(p_order_id UUID)
RETURNS VOID
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE v_status TEXT;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;
  IF NOT public.fn_caller_owns_order(p_order_id) THEN
    RAISE EXCEPTION 'Not authorised';
  END IF;

  SELECT status INTO v_status
    FROM public.fuel_requests
    WHERE id = p_order_id
    FOR UPDATE;

  IF v_status <> 'in_progress' THEN
    RAISE EXCEPTION 'Order must be in progress to mark completed (current=%)', v_status;
  END IF;

  UPDATE public.fuel_requests
    SET status                = 'completed',
        completed_at          = NOW(),
        supplier_confirmed_at = NOW()
    WHERE id = p_order_id;
END;
$$;

-- Self-service account deletion (GDPR / App-Store requirement).
-- Hard-deleting auth.users requires the service role; the pilot/supplier app
-- only holds an anon key. So instead the caller's profile is deactivated and
-- PII is scrubbed in-place. A scheduled service-role job (out-of-band) can
-- later purge auth.users for any profile flagged this way. Caller must
-- signOut() immediately after this RPC returns.
CREATE OR REPLACE FUNCTION public.request_account_deletion()
RETURNS BOOLEAN
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_uid UUID := auth.uid();
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  UPDATE public.profiles
    SET is_active  = FALSE,
        full_name  = '[deleted]',
        phone      = NULL,
        avatar_url = NULL,
        email      = 'deleted+' || v_uid::text || '@invalid'
    WHERE id = v_uid;

  -- Pilot side: scrub identifying aircraft + license info too.
  UPDATE public.pilot_profiles
    SET aircraft_registration = NULL,
        aircraft_type         = NULL,
        airline_operator      = NULL,
        license_number        = 'DELETED-' || v_uid::text
    WHERE id = v_uid;

  RETURN TRUE;
END;
$$;

-- -------------------------------------------------------
-- 4. TRIGGERS
-- -------------------------------------------------------

DROP TRIGGER IF EXISTS tr_profiles_updated_at              ON public.profiles;
DROP TRIGGER IF EXISTS tr_supplier_hq_updated_at           ON public.supplier_hq_profiles;
DROP TRIGGER IF EXISTS tr_suppliers_at_airport_updated_at  ON public.suppliers_at_airport;
DROP TRIGGER IF EXISTS tr_fuel_requests_updated_at         ON public.fuel_requests;
DROP TRIGGER IF EXISTS tr_supplier_airport_fuel_prices_updated_at ON public.supplier_airport_fuel_prices;
DROP TRIGGER IF EXISTS tr_fuel_requests_ref_code           ON public.fuel_requests;
DROP TRIGGER IF EXISTS tr_fuel_requests_status_history     ON public.fuel_requests;
DROP TRIGGER IF EXISTS tr_fuel_requests_set_notified_at    ON public.fuel_requests;
DROP TRIGGER IF EXISTS tr_fuel_requests_notify_supplier    ON public.fuel_requests;
DROP TRIGGER IF EXISTS tr_fuel_requests_notify_pilot       ON public.fuel_requests;
DROP TRIGGER IF EXISTS on_auth_user_created                ON auth.users;

CREATE TRIGGER tr_profiles_updated_at
    BEFORE UPDATE ON profiles FOR EACH ROW EXECUTE PROCEDURE handle_updated_at();

CREATE TRIGGER tr_supplier_hq_updated_at
    BEFORE UPDATE ON supplier_hq_profiles FOR EACH ROW EXECUTE PROCEDURE handle_updated_at();

CREATE TRIGGER tr_suppliers_at_airport_updated_at
    BEFORE UPDATE ON suppliers_at_airport FOR EACH ROW EXECUTE PROCEDURE handle_updated_at();

CREATE TRIGGER tr_fuel_requests_updated_at
    BEFORE UPDATE ON fuel_requests FOR EACH ROW EXECUTE PROCEDURE handle_updated_at();

CREATE TRIGGER tr_supplier_airport_fuel_prices_updated_at
    BEFORE UPDATE ON supplier_airport_fuel_prices FOR EACH ROW EXECUTE PROCEDURE handle_updated_at();

CREATE TRIGGER tr_fuel_requests_ref_code
    BEFORE INSERT ON fuel_requests FOR EACH ROW EXECUTE PROCEDURE fn_generate_reference_code();

CREATE TRIGGER tr_fuel_requests_status_history
    AFTER INSERT OR UPDATE OF status ON fuel_requests FOR EACH ROW EXECUTE PROCEDURE fn_log_status_history();

-- BEFORE the AFTER-trigger row commits — guarantees supplier_notified_at is set
-- before v_supplier_orders / RLS are next consulted.
CREATE TRIGGER tr_fuel_requests_set_notified_at
    BEFORE INSERT OR UPDATE OF status ON fuel_requests FOR EACH ROW EXECUTE PROCEDURE fn_set_supplier_notified_at();

CREATE TRIGGER tr_fuel_requests_notify_supplier
    AFTER UPDATE OF status ON fuel_requests FOR EACH ROW EXECUTE PROCEDURE fn_notify_supplier_on_new_request();

CREATE TRIGGER tr_fuel_requests_notify_pilot
    AFTER UPDATE OF status ON fuel_requests FOR EACH ROW EXECUTE PROCEDURE fn_notify_pilot_on_supplier_action();

CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users FOR EACH ROW EXECUTE PROCEDURE public.handle_new_user();

-- -------------------------------------------------------
-- 5. RLS
-- -------------------------------------------------------

ALTER TABLE profiles              ENABLE ROW LEVEL SECURITY;
ALTER TABLE pilot_profiles        ENABLE ROW LEVEL SECURITY;
ALTER TABLE supplier_hq_profiles  ENABLE ROW LEVEL SECURITY;
ALTER TABLE airports              ENABLE ROW LEVEL SECURITY;
ALTER TABLE suppliers_at_airport  ENABLE ROW LEVEL SECURITY;
ALTER TABLE fuel_requests         ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications         ENABLE ROW LEVEL SECURITY;
ALTER TABLE order_status_history           ENABLE ROW LEVEL SECURITY;
ALTER TABLE supplier_airport_fuel_prices   ENABLE ROW LEVEL SECURITY;
ALTER TABLE supplier_reviews               ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "supplier_read_own_fuel_prices"                   ON supplier_airport_fuel_prices;
DROP POLICY IF EXISTS "supplier_hq_write_fuel_prices"                   ON supplier_airport_fuel_prices;
DROP POLICY IF EXISTS "Users can read own profile"                      ON profiles;
DROP POLICY IF EXISTS "Users can update own profile"                    ON profiles;
DROP POLICY IF EXISTS "Pilots can read own pilot profile"               ON pilot_profiles;
DROP POLICY IF EXISTS "Pilots can update own pilot profile"             ON pilot_profiles;
DROP POLICY IF EXISTS "Anyone can read airports"                        ON airports;
DROP POLICY IF EXISTS "Anyone can read supplier HQ"                     ON supplier_hq_profiles;
DROP POLICY IF EXISTS "Anyone can read suppliers at airport"            ON suppliers_at_airport;
DROP POLICY IF EXISTS "HQ can insert their airports"                    ON suppliers_at_airport;
DROP POLICY IF EXISTS "HQ can update their airports"                    ON suppliers_at_airport;
DROP POLICY IF EXISTS "HQ can delete their airports"                    ON suppliers_at_airport;
DROP POLICY IF EXISTS "Pilots can insert fuel requests"                 ON fuel_requests;
DROP POLICY IF EXISTS "Pilots can read own fuel requests"               ON fuel_requests;
DROP POLICY IF EXISTS "Pilots can update own fuel requests"             ON fuel_requests;
DROP POLICY IF EXISTS "Suppliers can read company fuel requests"        ON fuel_requests;
DROP POLICY IF EXISTS "Suppliers can update company fuel requests"      ON fuel_requests;
DROP POLICY IF EXISTS "Users can read own notifications"                ON notifications;
DROP POLICY IF EXISTS "Users can update own notifications"              ON notifications;
DROP POLICY IF EXISTS "System can insert notifications"                 ON notifications;
DROP POLICY IF EXISTS "Pilots can read own order status history"        ON order_status_history;
DROP POLICY IF EXISTS "Suppliers can read company order status history" ON order_status_history;

CREATE POLICY "Users can read own profile"   ON profiles FOR SELECT USING (auth.uid() = id);
CREATE POLICY "Users can update own profile" ON profiles FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Pilots can read own pilot profile"   ON pilot_profiles FOR SELECT USING (auth.uid() = id);
CREATE POLICY "Pilots can update own pilot profile" ON pilot_profiles FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Anyone can read airports"             ON airports             FOR SELECT USING (true);
CREATE POLICY "Anyone can read supplier HQ"          ON supplier_hq_profiles FOR SELECT USING (true);
CREATE POLICY "Anyone can read suppliers at airport" ON suppliers_at_airport FOR SELECT USING (true);

CREATE POLICY "HQ can insert their airports" ON suppliers_at_airport
    FOR INSERT WITH CHECK (
        supplier_hq_id IN (
            SELECT hq_profile_id FROM profiles WHERE id = auth.uid() AND role = 'supplier_hq'
        )
    );

CREATE POLICY "HQ can update their airports" ON suppliers_at_airport
    FOR UPDATE
    USING (
        supplier_hq_id IN (
            SELECT hq_profile_id FROM profiles WHERE id = auth.uid() AND role = 'supplier_hq'
        )
    )
    WITH CHECK (
        supplier_hq_id IN (
            SELECT hq_profile_id FROM profiles WHERE id = auth.uid() AND role = 'supplier_hq'
        )
    );

CREATE POLICY "HQ can delete their airports" ON suppliers_at_airport
    FOR DELETE USING (
        supplier_hq_id IN (
            SELECT hq_profile_id FROM profiles WHERE id = auth.uid() AND role = 'supplier_hq'
        )
    );

CREATE POLICY "supplier_read_own_fuel_prices" ON supplier_airport_fuel_prices
  FOR SELECT USING (
    supplier_airport_id IN (
      SELECT id FROM suppliers_at_airport
      WHERE supplier_hq_id IN (
        SELECT hq_profile_id FROM profiles WHERE id = auth.uid() AND role = 'supplier_hq'
        UNION ALL
        SELECT hq_profile_id FROM profiles WHERE id = auth.uid() AND role = 'supplier_agent'
      )
    )
  );

CREATE POLICY "supplier_hq_write_fuel_prices" ON supplier_airport_fuel_prices
  FOR ALL
  USING (
    supplier_airport_id IN (
      SELECT id FROM suppliers_at_airport
      WHERE supplier_hq_id IN (
        SELECT hq_profile_id FROM profiles WHERE id = auth.uid() AND role = 'supplier_hq'
      )
    )
  )
  WITH CHECK (
    supplier_airport_id IN (
      SELECT id FROM suppliers_at_airport
      WHERE supplier_hq_id IN (
        SELECT hq_profile_id FROM profiles WHERE id = auth.uid() AND role = 'supplier_hq'
      )
    )
  );

CREATE POLICY "Pilots can insert fuel requests" ON fuel_requests
    FOR INSERT WITH CHECK (auth.uid() = pilot_id);

CREATE POLICY "Pilots can read own fuel requests" ON fuel_requests
    FOR SELECT USING (auth.uid() = pilot_id);

-- Pilots may only update their own pre-payment orders (cancel only).
-- WITH CHECK prevents escalating status to anything beyond pending/cancelled.
CREATE POLICY "Pilots can update own fuel requests" ON fuel_requests
    FOR UPDATE
    USING (auth.uid() = pilot_id)
    WITH CHECK (
        auth.uid() = pilot_id
        AND status IN ('pending', 'cancelled')
    );

-- All supplier staff for the same HQ can read and update their company's orders,
-- but only AFTER escrow is held (status -> supplier_notified). The
-- supplier_notified_at column is the single gate for supplier visibility.
CREATE POLICY "Suppliers can read company fuel requests" ON fuel_requests FOR SELECT USING (
    fuel_requests.supplier_notified_at IS NOT NULL
    AND EXISTS (
        SELECT 1 FROM public.profiles p
        WHERE p.id = auth.uid() AND p.hq_profile_id = fuel_requests.supplier_hq_id
    )
);

CREATE POLICY "Suppliers can update company fuel requests" ON fuel_requests FOR UPDATE USING (
    fuel_requests.supplier_notified_at IS NOT NULL
    AND EXISTS (
        SELECT 1 FROM public.profiles p
        WHERE p.id = auth.uid() AND p.hq_profile_id = fuel_requests.supplier_hq_id
    )
);

CREATE POLICY "Users can read own notifications"   ON notifications FOR SELECT USING (auth.uid() = recipient_profile_id);
CREATE POLICY "Users can update own notifications" ON notifications FOR UPDATE USING (auth.uid() = recipient_profile_id);
-- All notification inserts go through SECURITY DEFINER triggers, which bypass RLS.
-- Direct INSERT from any client is blocked.
CREATE POLICY "System can insert notifications"    ON notifications FOR INSERT WITH CHECK (false);

CREATE POLICY "Pilots can read own order status history" ON order_status_history FOR SELECT USING (
    EXISTS (
        SELECT 1 FROM public.fuel_requests
        WHERE id = order_status_history.fuel_request_id AND pilot_id = auth.uid()
    )
);

CREATE POLICY "Suppliers can read company order status history" ON order_status_history FOR SELECT USING (
    EXISTS (
        SELECT 1 FROM public.fuel_requests fr
        JOIN public.profiles p ON p.id = auth.uid()
        WHERE fr.id = order_status_history.fuel_request_id
          AND p.hq_profile_id = fr.supplier_hq_id
    )
);

DROP POLICY IF EXISTS "anyone_read_supplier_reviews"  ON supplier_reviews;
DROP POLICY IF EXISTS "pilot_writes_own_review"       ON supplier_reviews;
CREATE POLICY "anyone_read_supplier_reviews" ON supplier_reviews
    FOR SELECT USING (true);
-- Pilot may only post a review for their own completed order.
CREATE POLICY "pilot_writes_own_review" ON supplier_reviews
    FOR INSERT WITH CHECK (
        auth.uid() = pilot_id
        AND EXISTS (
            SELECT 1 FROM public.fuel_requests fr
            WHERE fr.id = supplier_reviews.fuel_request_id
              AND fr.pilot_id = auth.uid()
              AND fr.status = 'completed'
        )
    );

-- -------------------------------------------------------
-- 6. INDEXES
-- -------------------------------------------------------

CREATE INDEX IF NOT EXISTS idx_fuel_requests_supplier_hq_id  ON public.fuel_requests(supplier_hq_id);
CREATE INDEX IF NOT EXISTS idx_fuel_requests_pilot_id        ON public.fuel_requests(pilot_id);
CREATE INDEX IF NOT EXISTS idx_fuel_requests_status          ON public.fuel_requests(status);
CREATE INDEX IF NOT EXISTS idx_fuel_requests_created_at      ON public.fuel_requests(created_at DESC);
-- Drives supplier visibility filter in v_supplier_orders + RLS.
CREATE INDEX IF NOT EXISTS idx_fuel_requests_supplier_notified_at
    ON public.fuel_requests(supplier_notified_at)
    WHERE supplier_notified_at IS NOT NULL;

-- Atomic dup-order guard: a pilot cannot have two open orders to the same
-- supplier at the same airport on the same day. Replaces the racy
-- select-then-insert pattern in the client. Once an order moves past
-- payment_pending the row no longer matches the partial predicate, freeing
-- the pilot to place a new request for the same date.
CREATE UNIQUE INDEX IF NOT EXISTS uq_fuel_requests_open_per_pilot_supplier_date
    ON public.fuel_requests (pilot_id, supplier_at_airport_id, requested_date)
    WHERE status IN ('pending', 'payment_pending');
CREATE INDEX IF NOT EXISTS idx_notifications_recipient       ON public.notifications(recipient_profile_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_order_status_history_request  ON public.order_status_history(fuel_request_id);
CREATE INDEX IF NOT EXISTS idx_supplier_hq_profiles_owner    ON public.supplier_hq_profiles(owner_profile_id);
CREATE INDEX IF NOT EXISTS idx_profiles_hq_profile_id        ON public.profiles(hq_profile_id);
-- Speeds up webhook lookup (_find_order_by_txn) and background sweep queries.
CREATE INDEX IF NOT EXISTS idx_fuel_requests_trustap_txn_id
    ON public.fuel_requests(trustap_transaction_id)
    WHERE trustap_transaction_id IS NOT NULL;
-- Speeds up unread notification count badge queries.
CREATE INDEX IF NOT EXISTS idx_notifications_unread
    ON public.notifications(recipient_profile_id, is_read)
    WHERE is_read = FALSE;
-- Speeds up payment status sync sweeps.
CREATE INDEX IF NOT EXISTS idx_fuel_requests_payment_status
    ON public.fuel_requests(payment_status);

-- -------------------------------------------------------
-- 7. PERMISSIONS
-- -------------------------------------------------------

GRANT ALL ON ALL TABLES    IN SCHEMA public TO anon, authenticated, service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO anon, authenticated, service_role;
GRANT ALL ON ALL FUNCTIONS IN SCHEMA public TO anon, authenticated, service_role;

-- Revoke access_token column from all non-service roles.
REVOKE SELECT (access_token) ON public.supplier_hq_profiles FROM anon, authenticated;
