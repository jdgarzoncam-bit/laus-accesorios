-- LAUS Accesorios · migration 0006 · commerce operations foundation
-- Additive only: preserves current catalog, inventory, sales and WhatsApp lead records.
CREATE TABLE IF NOT EXISTS public.customers (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), full_name text NOT NULL, email text, phone text,
 notes text NOT NULL DEFAULT '', marketing_consent boolean NOT NULL DEFAULT false,
 created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(),
 CONSTRAINT customers_contact_check CHECK (email IS NOT NULL OR phone IS NOT NULL)
);
CREATE INDEX IF NOT EXISTS customers_phone_idx ON public.customers(phone);
CREATE INDEX IF NOT EXISTS customers_email_idx ON public.customers(email);
CREATE TABLE IF NOT EXISTS public.suppliers (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), name text NOT NULL, contact_name text NOT NULL DEFAULT '',
 email text NOT NULL DEFAULT '', phone text NOT NULL DEFAULT '', tax_id text NOT NULL DEFAULT '',
 address text NOT NULL DEFAULT '', notes text NOT NULL DEFAULT '', is_active boolean NOT NULL DEFAULT true,
 created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX IF NOT EXISTS suppliers_name_lower_uidx ON public.suppliers(lower(name));
CREATE TABLE IF NOT EXISTS public.purchase_orders (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), order_number bigint GENERATED ALWAYS AS IDENTITY UNIQUE,
 supplier_id uuid NOT NULL REFERENCES public.suppliers(id) ON DELETE RESTRICT,
 status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','sent','partially_received','received','cancelled')),
 subtotal_cop integer NOT NULL DEFAULT 0 CHECK (subtotal_cop >= 0),
 shipping_cost_cop integer NOT NULL DEFAULT 0 CHECK (shipping_cost_cop >= 0), notes text NOT NULL DEFAULT '',
 ordered_at timestamptz, expected_at timestamptz, received_at timestamptz,
 actor_user_id uuid REFERENCES neon_auth."user"(id) ON DELETE SET NULL,
 created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.purchase_order_items (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 purchase_order_id uuid NOT NULL REFERENCES public.purchase_orders(id) ON DELETE CASCADE,
 product_id uuid REFERENCES public.products(id) ON DELETE SET NULL,
 product_reference text NOT NULL, product_name text NOT NULL,
 quantity_ordered integer NOT NULL CHECK (quantity_ordered > 0),
 quantity_received integer NOT NULL DEFAULT 0 CHECK (quantity_received >= 0),
 unit_cost_cop integer NOT NULL CHECK (unit_cost_cop >= 0),
 line_total_cop integer NOT NULL CHECK (line_total_cop >= 0),
 CONSTRAINT purchase_received_lte_ordered CHECK (quantity_received <= quantity_ordered)
);
CREATE INDEX IF NOT EXISTS purchase_orders_supplier_created_idx ON public.purchase_orders(supplier_id, created_at DESC);
CREATE INDEX IF NOT EXISTS purchase_order_items_order_idx ON public.purchase_order_items(purchase_order_id);
CREATE TABLE IF NOT EXISTS public.coupons (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), code text NOT NULL, description text NOT NULL DEFAULT '',
 discount_type text NOT NULL CHECK (discount_type IN ('percentage','fixed_amount')),
 discount_value integer NOT NULL CHECK (discount_value > 0), minimum_order_cop integer NOT NULL DEFAULT 0 CHECK (minimum_order_cop >= 0),
 usage_limit integer CHECK (usage_limit IS NULL OR usage_limit > 0), usage_count integer NOT NULL DEFAULT 0 CHECK (usage_count >= 0),
 starts_at timestamptz NOT NULL DEFAULT now(), ends_at timestamptz NOT NULL, is_active boolean NOT NULL DEFAULT false,
 created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(),
 CONSTRAINT coupons_valid_period CHECK (ends_at > starts_at),
 CONSTRAINT coupons_percentage_max CHECK (discount_type <> 'percentage' OR discount_value <= 100)
);
CREATE UNIQUE INDEX IF NOT EXISTS coupons_code_upper_uidx ON public.coupons(upper(code));
CREATE TABLE IF NOT EXISTS public.abandoned_carts (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), session_key text NOT NULL,
 items jsonb NOT NULL DEFAULT '[]'::jsonb CHECK (jsonb_typeof(items) = 'array'),
 total_cop integer NOT NULL DEFAULT 0 CHECK (total_cop >= 0), customer_name text, customer_email text, customer_phone text,
 contact_consent boolean NOT NULL DEFAULT false, recovered_at timestamptz,
 expires_at timestamptz NOT NULL DEFAULT (now() + interval '30 days'),
 created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(),
 CONSTRAINT abandoned_cart_contact_consent CHECK (contact_consent = false OR customer_email IS NOT NULL OR customer_phone IS NOT NULL)
);
CREATE INDEX IF NOT EXISTS abandoned_carts_session_created_idx ON public.abandoned_carts(session_key, created_at DESC);
CREATE INDEX IF NOT EXISTS abandoned_carts_recovery_idx ON public.abandoned_carts(recovered_at, expires_at);
ALTER TABLE public.whatsapp_leads ADD COLUMN IF NOT EXISTS customer_id uuid REFERENCES public.customers(id) ON DELETE SET NULL;
ALTER TABLE public.whatsapp_leads ADD COLUMN IF NOT EXISTS order_status text NOT NULL DEFAULT 'inquiry';
ALTER TABLE public.whatsapp_leads ADD COLUMN IF NOT EXISTS payment_status text NOT NULL DEFAULT 'not_required';
ALTER TABLE public.whatsapp_leads ADD COLUMN IF NOT EXISTS payment_reference text NOT NULL DEFAULT '';
ALTER TABLE public.whatsapp_leads ADD COLUMN IF NOT EXISTS shipping_carrier text NOT NULL DEFAULT '';
ALTER TABLE public.whatsapp_leads ADD COLUMN IF NOT EXISTS tracking_number text NOT NULL DEFAULT '';
ALTER TABLE public.whatsapp_leads ADD COLUMN IF NOT EXISTS shipping_address text NOT NULL DEFAULT '';
ALTER TABLE public.whatsapp_leads ADD COLUMN IF NOT EXISTS shipping_cost_cop integer NOT NULL DEFAULT 0 CHECK (shipping_cost_cop >= 0);
ALTER TABLE public.whatsapp_leads ADD COLUMN IF NOT EXISTS admin_notes text NOT NULL DEFAULT '';
ALTER TABLE public.whatsapp_leads ADD COLUMN IF NOT EXISTS confirmed_at timestamptz;
ALTER TABLE public.whatsapp_leads ADD COLUMN IF NOT EXISTS paid_at timestamptz;
ALTER TABLE public.whatsapp_leads ADD COLUMN IF NOT EXISTS preparing_at timestamptz;
ALTER TABLE public.whatsapp_leads ADD COLUMN IF NOT EXISTS shipped_at timestamptz;
ALTER TABLE public.whatsapp_leads ADD COLUMN IF NOT EXISTS delivered_at timestamptz;
ALTER TABLE public.whatsapp_leads ADD COLUMN IF NOT EXISTS cancelled_at timestamptz;
ALTER TABLE public.whatsapp_leads ADD CONSTRAINT whatsapp_leads_order_status_check CHECK (order_status IN ('inquiry','confirmed','paid','preparing','shipped','delivered','cancelled'));
ALTER TABLE public.whatsapp_leads ADD CONSTRAINT whatsapp_leads_payment_status_check CHECK (payment_status IN ('not_required','pending','paid','failed','refunded'));
ALTER TABLE public.sales ADD COLUMN IF NOT EXISTS customer_id uuid REFERENCES public.customers(id) ON DELETE SET NULL;
ALTER TABLE public.sales ADD COLUMN IF NOT EXISTS source_lead_id uuid UNIQUE REFERENCES public.whatsapp_leads(id) ON DELETE SET NULL;
ALTER TABLE public.sales ADD COLUMN IF NOT EXISTS payment_status text NOT NULL DEFAULT 'not_required';
ALTER TABLE public.sales ADD COLUMN IF NOT EXISTS payment_reference text NOT NULL DEFAULT '';
ALTER TABLE public.sales ADD COLUMN IF NOT EXISTS shipping_cost_cop integer NOT NULL DEFAULT 0 CHECK (shipping_cost_cop >= 0);
ALTER TABLE public.store_settings ADD COLUMN IF NOT EXISTS shipping_carriers text[] NOT NULL DEFAULT '{}';
ALTER TABLE public.store_settings ADD COLUMN IF NOT EXISTS default_shipping_message text NOT NULL DEFAULT 'Coordinamos el envío contigo antes de confirmar el pedido.';
ALTER TABLE public.store_settings ADD COLUMN IF NOT EXISTS online_payments_enabled boolean NOT NULL DEFAULT false;
ALTER TABLE public.store_settings ADD COLUMN IF NOT EXISTS payment_provider text NOT NULL DEFAULT '';
ALTER TABLE public.store_settings ADD COLUMN IF NOT EXISTS payment_instructions text NOT NULL DEFAULT '';
ALTER TABLE public.store_settings ADD COLUMN IF NOT EXISTS abandoned_cart_enabled boolean NOT NULL DEFAULT false;
ALTER TABLE public.store_settings ADD COLUMN IF NOT EXISTS seo_title text NOT NULL DEFAULT 'LAU''S Accesorios';
ALTER TABLE public.store_settings ADD COLUMN IF NOT EXISTS seo_description text NOT NULL DEFAULT 'Joyería y accesorios para expresar tu estilo.';
ALTER TABLE public.customers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.suppliers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.purchase_orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.purchase_order_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.coupons ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.abandoned_carts ENABLE ROW LEVEL SECURITY;
CREATE POLICY customers_admin_manage ON public.customers FOR ALL TO authenticated USING (public.is_laus_admin()) WITH CHECK (public.is_laus_admin());
CREATE POLICY suppliers_admin_manage ON public.suppliers FOR ALL TO authenticated USING (public.is_laus_admin()) WITH CHECK (public.is_laus_admin());
CREATE POLICY purchase_orders_admin_manage ON public.purchase_orders FOR ALL TO authenticated USING (public.is_laus_admin()) WITH CHECK (public.is_laus_admin());
CREATE POLICY purchase_order_items_admin_manage ON public.purchase_order_items FOR ALL TO authenticated USING (public.is_laus_admin()) WITH CHECK (public.is_laus_admin());
CREATE POLICY coupons_admin_manage ON public.coupons FOR ALL TO authenticated USING (public.is_laus_admin()) WITH CHECK (public.is_laus_admin());
CREATE POLICY coupons_public_read ON public.coupons FOR SELECT TO anonymous USING (is_active AND starts_at <= now() AND ends_at > now() AND (usage_limit IS NULL OR usage_count < usage_limit));
CREATE POLICY abandoned_carts_admin_manage ON public.abandoned_carts FOR ALL TO authenticated USING (public.is_laus_admin()) WITH CHECK (public.is_laus_admin());
CREATE POLICY abandoned_carts_public_insert ON public.abandoned_carts FOR INSERT TO anonymous WITH CHECK (length(session_key) BETWEEN 8 AND 100 AND jsonb_typeof(items) = 'array' AND (contact_consent = false OR customer_email IS NOT NULL OR customer_phone IS NOT NULL));
GRANT SELECT, INSERT, UPDATE, DELETE ON public.customers, public.suppliers, public.purchase_orders, public.purchase_order_items, public.coupons, public.abandoned_carts TO authenticated;
GRANT SELECT ON public.coupons TO anonymous;
GRANT INSERT ON public.abandoned_carts TO anonymous;
