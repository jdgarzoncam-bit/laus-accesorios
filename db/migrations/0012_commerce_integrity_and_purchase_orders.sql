-- LAU'S Accesorios · migration 0012 · transactional purchasing and commerce integrity
-- Apply only to the isolated Neon QA branch before any production plan.

ALTER TABLE public.purchase_order_items
  ADD COLUMN IF NOT EXISTS variant_id uuid REFERENCES public.product_variants(id) ON DELETE SET NULL;
ALTER TABLE public.purchase_order_items
  ADD COLUMN IF NOT EXISTS variant_label text NOT NULL DEFAULT '';
ALTER TABLE public.sale_items
  ADD COLUMN IF NOT EXISTS variant_id uuid REFERENCES public.product_variants(id) ON DELETE SET NULL;
ALTER TABLE public.sale_items
  ADD COLUMN IF NOT EXISTS variant_label text NOT NULL DEFAULT '';

-- Restrict anonymous inserts to fields genuinely supplied by the public storefront.
REVOKE INSERT ON public.whatsapp_leads FROM PUBLIC, anonymous;
GRANT INSERT (session_key, items, total_cop, status, whatsapp_url, coupon_id, coupon_code, discount_cop)
  ON public.whatsapp_leads TO anonymous;
REVOKE INSERT ON public.abandoned_carts FROM PUBLIC, anonymous;
GRANT INSERT (session_key, items, total_cop, customer_name, customer_email, customer_phone, contact_consent)
  ON public.abandoned_carts TO anonymous;
REVOKE INSERT ON public.catalog_events FROM PUBLIC, anonymous;
GRANT INSERT (event_type, product_id, category_id, session_key, metadata)
  ON public.catalog_events TO anonymous;

ALTER FUNCTION public.get_public_product_stock() SET search_path TO pg_catalog, public;

CREATE OR REPLACE FUNCTION public.create_purchase_order(
  p_supplier_id uuid, p_notes text, p_expected_at timestamptz, p_items jsonb
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $function$
DECLARE
  v_order_id uuid;
  v_item jsonb;
  v_product_id uuid;
  v_variant_id uuid;
  v_quantity integer;
  v_unit_cost integer;
  v_subtotal bigint := 0;
  v_product public.products%ROWTYPE;
  v_variant public.product_variants%ROWTYPE;
  v_actor uuid;
BEGIN
  IF NOT public.is_laus_admin() THEN RAISE EXCEPTION 'Acceso administrativo requerido'; END IF;
  IF jsonb_typeof(p_items) IS DISTINCT FROM 'array' THEN
    RAISE EXCEPTION 'La orden debe incluir una lista de productos';
  END IF;
  IF jsonb_array_length(p_items) NOT BETWEEN 1 AND 50 THEN
    RAISE EXCEPTION 'La orden debe incluir entre 1 y 50 productos';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.suppliers s WHERE s.id=p_supplier_id AND s.is_active=true) THEN
    RAISE EXCEPTION 'Selecciona un proveedor activo';
  END IF;
  v_actor := NULLIF(current_setting('request.jwt.claims', true)::jsonb ->> 'sub', '')::uuid;

  -- Validate every line before creating the order, so no orphan header can remain.
  FOR v_item IN SELECT value FROM jsonb_array_elements(p_items)
  LOOP
    v_product_id := NULLIF(v_item ->> 'product_id', '')::uuid;
    v_quantity := NULLIF(v_item ->> 'quantity', '')::integer;
    v_unit_cost := NULLIF(v_item ->> 'unit_cost_cop', '')::integer;
    IF v_product_id IS NULL OR v_quantity IS NULL OR v_quantity < 1 OR v_quantity > 100000
       OR v_unit_cost IS NULL OR v_unit_cost < 0 THEN
      RAISE EXCEPTION 'Una línea de compra tiene producto, cantidad o costo inválido';
    END IF;
    SELECT * INTO v_product FROM public.products p WHERE p.id=v_product_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'Uno de los productos ya no existe'; END IF;
    v_variant_id := NULLIF(v_item ->> 'variant_id', '')::uuid;
    IF v_variant_id IS NOT NULL THEN
      SELECT * INTO v_variant FROM public.product_variants pv
      WHERE pv.id=v_variant_id AND pv.product_id=v_product_id AND pv.is_active=true;
      IF NOT FOUND THEN RAISE EXCEPTION 'La variante no pertenece al producto o está inactiva'; END IF;
    END IF;
    v_subtotal := v_subtotal + v_quantity::bigint * v_unit_cost::bigint;
    IF v_subtotal > 2147483647 THEN RAISE EXCEPTION 'El subtotal de la orden supera el límite permitido'; END IF;
  END LOOP;

  INSERT INTO public.purchase_orders(
    supplier_id,status,subtotal_cop,notes,expected_at,actor_user_id
  ) VALUES (
    p_supplier_id,'draft',v_subtotal::integer,COALESCE(p_notes,''),p_expected_at,v_actor
  ) RETURNING id INTO v_order_id;

  FOR v_item IN SELECT value FROM jsonb_array_elements(p_items)
  LOOP
    v_product_id := (v_item ->> 'product_id')::uuid;
    v_quantity := (v_item ->> 'quantity')::integer;
    v_unit_cost := (v_item ->> 'unit_cost_cop')::integer;
    v_variant_id := NULLIF(v_item ->> 'variant_id', '')::uuid;
    SELECT * INTO v_product FROM public.products p WHERE p.id=v_product_id;
    IF v_variant_id IS NOT NULL THEN
      SELECT * INTO v_variant FROM public.product_variants pv WHERE pv.id=v_variant_id;
    ELSE
      v_variant := NULL;
    END IF;
    INSERT INTO public.purchase_order_items(
      purchase_order_id,product_id,variant_id,variant_label,
      product_reference,product_name,quantity_ordered,unit_cost_cop,line_total_cop
    ) VALUES (
      v_order_id,v_product_id,v_variant_id,COALESCE(v_variant.label,''),
      v_product.reference,v_product.name,v_quantity,v_unit_cost,v_quantity*v_unit_cost
    );
  END LOOP;
  RETURN v_order_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.receive_purchase_order(p_purchase_order_id uuid)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $function$
DECLARE
  v_order public.purchase_orders%ROWTYPE;
  v_item public.purchase_order_items%ROWTYPE;
  v_inventory_id uuid;
  v_quantity integer;
  v_count integer := 0;
  v_actor uuid;
BEGIN
  IF NOT public.is_laus_admin() THEN RAISE EXCEPTION 'Acceso administrativo requerido'; END IF;
  SELECT * INTO v_order FROM public.purchase_orders WHERE id=p_purchase_order_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'La orden de compra no existe'; END IF;
  IF v_order.status='received' THEN RETURN v_order.id; END IF;
  IF v_order.status NOT IN ('sent','partially_received') THEN
    RAISE EXCEPTION 'Marca la orden como enviada antes de recibir inventario';
  END IF;
  v_actor := NULLIF(current_setting('request.jwt.claims', true)::jsonb ->> 'sub', '')::uuid;

  FOR v_item IN
    SELECT * FROM public.purchase_order_items
    WHERE purchase_order_id=p_purchase_order_id
    FOR UPDATE
  LOOP
    v_quantity := v_item.quantity_ordered-v_item.quantity_received;
    IF v_quantity>0 THEN
      IF v_item.product_id IS NULL THEN RAISE EXCEPTION 'Un producto de la orden ya no existe'; END IF;
      IF v_item.variant_label<>'' AND v_item.variant_id IS NULL THEN
        RAISE EXCEPTION 'La variante % ya no existe; revisa la orden antes de recibirla',v_item.variant_label;
      END IF;
      INSERT INTO public.inventory AS inv(product_id,variant_id,quantity_on_hand,low_stock_threshold)
        VALUES(v_item.product_id,v_item.variant_id,v_quantity,0)
        ON CONFLICT (product_id,variant_id) DO UPDATE
        SET quantity_on_hand=inv.quantity_on_hand+EXCLUDED.quantity_on_hand,updated_at=now()
        RETURNING id INTO v_inventory_id;
      INSERT INTO public.inventory_movements(inventory_id,movement_type,quantity_delta,note,actor_user_id)
        VALUES(v_inventory_id,'restock',v_quantity,'Recepción de orden de compra '||v_order.order_number::text,v_actor);
      UPDATE public.purchase_order_items SET quantity_received=quantity_ordered WHERE id=v_item.id;
      v_count:=v_count+1;
    END IF;
  END LOOP;
  IF v_count=0 THEN RAISE EXCEPTION 'La orden no tiene productos pendientes de recibir'; END IF;
  UPDATE public.purchase_orders SET status='received',received_at=now(),updated_at=now()
  WHERE id=p_purchase_order_id;
  RETURN p_purchase_order_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.register_sale_from_lead(p_lead_id uuid)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $function$
DECLARE
  v_lead public.whatsapp_leads%ROWTYPE;
  v_coupon public.coupons%ROWTYPE;
  v_item jsonb;
  v_sale_id uuid;
  v_product_id uuid;
  v_variant_id uuid;
  v_variant_label text;
  v_quantity integer;
  v_stock integer;
  v_inventory_id uuid;
  v_unit_price integer;
  v_promo_price integer;
  v_unit_cost integer;
  v_subtotal bigint := 0;
  v_discount integer := 0;
  v_total bigint;
  v_items_count integer := 0;
  v_canonical_items jsonb := '[]'::jsonb;
  v_stock_check record;
  v_actor uuid;
BEGIN
  IF NOT public.is_laus_admin() THEN RAISE EXCEPTION 'Acceso administrativo requerido'; END IF;
  SELECT * INTO v_lead FROM public.whatsapp_leads WHERE id=p_lead_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'La solicitud no existe'; END IF;
  SELECT id INTO v_sale_id FROM public.sales WHERE source_lead_id=p_lead_id;
  IF FOUND THEN RETURN v_sale_id; END IF;
  IF v_lead.order_status NOT IN ('confirmed','paid','preparing','shipped','delivered') THEN
    RAISE EXCEPTION 'Confirma la solicitud antes de registrar la venta';
  END IF;
  IF jsonb_typeof(v_lead.items) IS DISTINCT FROM 'array' THEN
    RAISE EXCEPTION 'La solicitud no contiene una lista de productos válida';
  END IF;
  IF jsonb_array_length(v_lead.items) NOT BETWEEN 1 AND 50 THEN
    RAISE EXCEPTION 'La solicitud debe contener entre 1 y 50 productos';
  END IF;
  v_actor := NULLIF(current_setting('request.jwt.claims', true)::jsonb ->> 'sub', '')::uuid;

  -- Rebuild line snapshots from trusted product, variant and promotion records.
  FOR v_item IN SELECT value FROM jsonb_array_elements(v_lead.items)
  LOOP
    v_product_id := COALESCE(
      NULLIF(v_item ->> 'product_id', '')::uuid,
      (SELECT p.id FROM public.products p WHERE p.reference=v_item ->> 'reference' LIMIT 1)
    );
    v_quantity := NULLIF(v_item ->> 'quantity', '')::integer;
    IF v_product_id IS NULL OR v_quantity IS NULL OR v_quantity<1 OR v_quantity>100 THEN
      RAISE EXCEPTION 'Un producto de la solicitud tiene una cantidad o referencia inválida';
    END IF;
    SELECT * INTO v_lead FROM public.whatsapp_leads WHERE id=p_lead_id;
    -- Restore the locked lead row after the product lookup below.
    SELECT * INTO v_coupon FROM public.coupons WHERE false;
  END LOOP;
END;
$function$;
