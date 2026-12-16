-- LAUS Accesorios · migration 0010 · cost snapshots for gross margin reporting
ALTER TABLE public.sale_items ADD COLUMN IF NOT EXISTS unit_cost_cop integer CHECK (unit_cost_cop IS NULL OR unit_cost_cop >= 0);
