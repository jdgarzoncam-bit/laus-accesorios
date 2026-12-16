-- LAUS Accesorios · migration 0007 · coupon tracking on commercial requests
ALTER TABLE public.whatsapp_leads ADD COLUMN IF NOT EXISTS coupon_id uuid REFERENCES public.coupons(id) ON DELETE SET NULL;
ALTER TABLE public.whatsapp_leads ADD COLUMN IF NOT EXISTS coupon_code text NOT NULL DEFAULT '';
ALTER TABLE public.whatsapp_leads ADD COLUMN IF NOT EXISTS discount_cop integer NOT NULL DEFAULT 0 CHECK (discount_cop >= 0);
ALTER TABLE public.whatsapp_leads ADD COLUMN IF NOT EXISTS coupon_redeemed_at timestamptz;
ALTER TABLE public.sales ADD COLUMN IF NOT EXISTS coupon_id uuid REFERENCES public.coupons(id) ON DELETE SET NULL;
ALTER TABLE public.sales ADD COLUMN IF NOT EXISTS coupon_code text NOT NULL DEFAULT '';
ALTER TABLE public.sales ADD COLUMN IF NOT EXISTS discount_cop integer NOT NULL DEFAULT 0 CHECK (discount_cop >= 0);