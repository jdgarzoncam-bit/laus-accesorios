-- LAU'S Accesorios · migration 0017 · only published products may be sold from WhatsApp leads
-- Replaces register_sale_from_lead with an additional server-side publication-state check.
CREATE OR REPLACE FUNCTION public.register_sale_from_lead(p_lead_id uuid)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $function$
DECLARE
  v_lead public.whatsapp_leads%ROWTYPE;
  v_coupon public.coupons%ROWTYPE;
  v_product public.products%ROWTYPE;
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
    SELECT * INTO v_product FROM public.products p WHERE p.id=v_product_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'Uno de los productos de la solicitud ya no existe'; END IF;
    IF v_product.status<>'published' THEN RAISE EXCEPTION 'El producto ya no está publicado'; END IF;

    v_variant_id := NULL;
    v_variant_label := NULLIF(BTRIM(v_item ->> 'variant'), '');
    IF v_variant_label IS NOT NULL THEN
      SELECT pv.id,pv.label INTO v_variant_id,v_variant_label
      FROM public.product_variants pv
      WHERE pv.product_id=v_product_id AND pv.label=v_variant_label AND pv.is_active=true;
      IF NOT FOUND THEN RAISE EXCEPTION 'La variante % ya no está disponible',v_variant_label; END IF;
    END IF;

    SELECT MIN(
      CASE
        WHEN pr.discount_type='percentage'
          THEN ROUND(v_product.price_cop * (100-pr.discount_value) / 100.0)::integer
        ELSE GREATEST(0,v_product.price_cop-pr.discount_value)
      END
    )::integer
    INTO v_promo_price
    FROM public.product_promotions pp
    JOIN public.promotions pr ON pr.id=pp.promotion_id
    WHERE pp.product_id=v_product_id
      AND pr.is_active=true AND pr.starts_at<=now() AND pr.ends_at>now();

    v_unit_price := COALESCE(v_promo_price,v_product.price_cop);
    v_subtotal := v_subtotal + v_unit_price::bigint * v_quantity::bigint;
    IF v_subtotal>2147483647 THEN RAISE EXCEPTION 'El total de la solicitud supera el límite permitido'; END IF;
    v_canonical_items := v_canonical_items || jsonb_build_array(jsonb_build_object(
      'product_id',v_product.id,
      'reference',v_product.reference,
      'name',v_product.name,
      'variant',v_variant_label,
      'variant_id',v_variant_id,
      'quantity',v_quantity,
      'unit_price',v_unit_price
    ));
    v_items_count:=v_items_count+1;
  END LOOP;

  -- Lock and validate aggregated quantities to prevent duplicate lines bypassing stock checks.
  FOR v_stock_check IN
    SELECT (entry ->> 'product_id')::uuid AS product_id,
           NULLIF(entry ->> 'variant_id','')::uuid AS variant_id,
           SUM((entry ->> 'quantity')::integer)::integer AS quantity
    FROM jsonb_array_elements(v_canonical_items) AS rows(entry)
    GROUP BY 1,2
  LOOP
    SELECT i.id,i.quantity_on_hand INTO v_inventory_id,v_stock
    FROM public.inventory i
    WHERE i.product_id=v_stock_check.product_id
      AND i.variant_id IS NOT DISTINCT FROM v_stock_check.variant_id
    FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'No existe inventario para uno de los productos solicitados'; END IF;
    IF v_stock<v_stock_check.quantity THEN RAISE EXCEPTION 'Existencias insuficientes para uno de los productos solicitados'; END IF;
  END LOOP;

  IF v_lead.coupon_id IS NOT NULL THEN
    SELECT * INTO v_coupon FROM public.coupons c
    WHERE c.id=v_lead.coupon_id
      AND UPPER(c.code)=UPPER(v_lead.coupon_code)
      AND c.is_active=true AND c.starts_at<=now() AND c.ends_at>now()
      AND (c.usage_limit IS NULL OR c.usage_count<c.usage_limit)
    FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'El cupón ya no está vigente o alcanzó su límite de uso'; END IF;
    IF v_subtotal<v_coupon.minimum_order_cop THEN RAISE EXCEPTION 'La compra no cumple el mínimo del cupón'; END IF;
    v_discount := LEAST(
      v_subtotal::integer,
      CASE WHEN v_coupon.discount_type='percentage'
        THEN ROUND(v_subtotal*v_coupon.discount_value/100.0)::integer
        ELSE v_coupon.discount_value
      END
    );
  ELSIF COALESCE(v_lead.coupon_code,'')<>'' OR COALESCE(v_lead.discount_cop,0)>0 THEN
    RAISE EXCEPTION 'El cupón de la solicitud no pudo validarse';
  END IF;

  v_total:=v_subtotal-v_discount;
  IF v_total<=0 OR v_total>2147483647 THEN RAISE EXCEPTION 'El total de venta calculado no es válido'; END IF;

  INSERT INTO public.sales(
    customer_id,source_lead_id,customer_name,channel,status,total_cop,notes,actor_user_id,
    payment_status,payment_reference,shipping_cost_cop,coupon_id,coupon_code,discount_cop
  ) VALUES (
    v_lead.customer_id,v_lead.id,COALESCE(v_lead.customer_name,''),'whatsapp','confirmed',
    v_total::integer,v_lead.admin_notes,v_actor,v_lead.payment_status,v_lead.payment_reference,
    v_lead.shipping_cost_cop,v_lead.coupon_id,COALESCE(v_coupon.code,''),v_discount
  ) RETURNING id INTO v_sale_id;

  FOR v_item IN SELECT value FROM jsonb_array_elements(v_canonical_items)
  LOOP
    v_product_id:=(v_item ->> 'product_id')::uuid;
    v_variant_id:=NULLIF(v_item ->> 'variant_id','')::uuid;
    v_variant_label:=COALESCE(v_item ->> 'variant','');
    v_quantity:=(v_item ->> 'quantity')::integer;
    v_unit_price:=(v_item ->> 'unit_price')::integer;
    SELECT i.id INTO v_inventory_id FROM public.inventory i
    WHERE i.product_id=v_product_id AND i.variant_id IS NOT DISTINCT FROM v_variant_id
    FOR UPDATE;
    UPDATE public.inventory SET quantity_on_hand=quantity_on_hand-v_quantity,updated_at=now()
    WHERE id=v_inventory_id;
    INSERT INTO public.inventory_movements(inventory_id,movement_type,quantity_delta,note,actor_user_id)
    VALUES(v_inventory_id,'sale',-v_quantity,'Venta desde solicitud WhatsApp '||p_lead_id::text,v_actor);

    v_unit_cost:=NULL;
    SELECT poi.unit_cost_cop INTO v_unit_cost
    FROM public.purchase_order_items poi
    JOIN public.purchase_orders po ON po.id=poi.purchase_order_id
    WHERE poi.product_id=v_product_id
      AND poi.variant_id IS NOT DISTINCT FROM v_variant_id
      AND po.status='received' AND poi.quantity_received>0
    ORDER BY po.received_at DESC NULLS LAST,po.created_at DESC
    LIMIT 1;

    INSERT INTO public.sale_items(
      sale_id,product_id,variant_id,variant_label,product_reference,product_name,
      quantity,unit_price_cop,line_total_cop,unit_cost_cop
    ) VALUES (
      v_sale_id,v_product_id,v_variant_id,v_variant_label,
      v_item ->> 'reference',v_item ->> 'name',v_quantity,v_unit_price,
      v_unit_price*v_quantity,v_unit_cost
    );
  END LOOP;

  IF v_lead.coupon_id IS NOT NULL THEN
    UPDATE public.coupons SET usage_count=usage_count+1,updated_at=now()
    WHERE id=v_lead.coupon_id AND (usage_limit IS NULL OR usage_count<usage_limit);
    IF NOT FOUND THEN RAISE EXCEPTION 'El cupón alcanzó su límite de uso'; END IF;
  END IF;

  UPDATE public.whatsapp_leads
  SET items=v_canonical_items,total_cop=v_total::integer,discount_cop=v_discount,
      coupon_code=COALESCE(v_coupon.code,''),coupon_redeemed_at=CASE WHEN v_lead.coupon_id IS NOT NULL THEN now() ELSE coupon_redeemed_at END,
      updated_at=now()
  WHERE id=p_lead_id;

  RETURN v_sale_id;
END;
$function$;
