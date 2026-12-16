CREATE OR REPLACE FUNCTION public.register_sale_from_lead(p_lead_id uuid)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $function$
DECLARE
  v_lead public.whatsapp_leads%ROWTYPE;
  v_item jsonb;
  v_sale_id uuid;
  v_product_id uuid;
  v_variant_id uuid;
  v_inventory_id uuid;
  v_quantity integer;
  v_stock integer;
  v_unit_price integer;
  v_unit_cost integer;
  v_variant_label text;
  v_items_count integer := 0;
BEGIN
  IF NOT public.is_laus_admin() THEN
    RAISE EXCEPTION 'Acceso administrativo requerido';
  END IF;
  SELECT * INTO v_lead FROM public.whatsapp_leads WHERE id = p_lead_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'La solicitud no existe'; END IF;
  SELECT id INTO v_sale_id FROM public.sales WHERE source_lead_id = p_lead_id;
  IF FOUND THEN RETURN v_sale_id; END IF;
  IF v_lead.order_status NOT IN ('confirmed','paid','preparing','shipped','delivered') THEN
    RAISE EXCEPTION 'Confirma la solicitud antes de registrar la venta';
  END IF;
  INSERT INTO public.sales(customer_id, source_lead_id, customer_name, channel, status, total_cop, notes, actor_user_id, payment_status, payment_reference, shipping_cost_cop, coupon_id, coupon_code, discount_cop)
  VALUES(v_lead.customer_id, v_lead.id, coalesce(v_lead.customer_name,''), 'whatsapp', 'confirmed', v_lead.total_cop, v_lead.admin_notes, v_lead.handled_by, v_lead.payment_status, v_lead.payment_reference, v_lead.shipping_cost_cop, v_lead.coupon_id, v_lead.coupon_code, v_lead.discount_cop)
  RETURNING id INTO v_sale_id;
  FOR v_item IN SELECT value FROM jsonb_array_elements(v_lead.items)
  LOOP
    v_items_count := v_items_count + 1;
    v_product_id := coalesce(nullif(v_item->>'product_id','')::uuid, (SELECT p.id FROM public.products p WHERE p.reference = v_item->>'reference' LIMIT 1));
    v_quantity := coalesce(nullif(v_item->>'quantity','')::integer,0);
    v_unit_price := coalesce(nullif(v_item->>'unit_price','')::integer,0);
    v_variant_label := nullif(v_item->>'variant','');
    IF v_product_id IS NULL OR v_quantity <= 0 THEN RAISE EXCEPTION 'Un producto de la solicitud tiene datos incompletos'; END IF;
    v_variant_id := NULL;
    IF v_variant_label IS NOT NULL THEN
      SELECT pv.id INTO v_variant_id FROM public.product_variants pv WHERE pv.product_id=v_product_id AND pv.label=v_variant_label AND pv.is_active LIMIT 1;
      IF NOT FOUND THEN RAISE EXCEPTION 'No se encontró la variante % del producto %', v_variant_label, v_item->>'name'; END IF;
    END IF;
    SELECT i.id, i.quantity_on_hand INTO v_inventory_id, v_stock
      FROM public.inventory i
      WHERE i.product_id=v_product_id AND i.variant_id IS NOT DISTINCT FROM v_variant_id
      FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'No existe inventario para el producto %', v_item->>'name'; END IF;
    IF v_stock < v_quantity THEN RAISE EXCEPTION 'Existencias insuficientes para %', v_item->>'name'; END IF;
    UPDATE public.inventory SET quantity_on_hand=quantity_on_hand-v_quantity, updated_at=now() WHERE id=v_inventory_id;
    INSERT INTO public.inventory_movements(inventory_id,movement_type,quantity_delta,note,actor_user_id)
      VALUES(v_inventory_id,'sale',-v_quantity,'Venta desde solicitud WhatsApp '||p_lead_id::text,v_lead.handled_by);
    v_unit_cost := NULL;
    SELECT poi.unit_cost_cop INTO v_unit_cost
      FROM public.purchase_order_items poi
      JOIN public.purchase_orders po ON po.id=poi.purchase_order_id
      WHERE poi.product_id=v_product_id AND po.status='received' AND poi.quantity_received>0
      ORDER BY po.received_at DESC NULLS LAST, po.created_at DESC
      LIMIT 1;
    INSERT INTO public.sale_items(sale_id,product_id,product_reference,product_name,quantity,unit_price_cop,line_total_cop,unit_cost_cop)
      VALUES(v_sale_id,v_product_id,coalesce(v_item->>'reference',''),coalesce(v_item->>'name','Producto'),v_quantity,v_unit_price,v_unit_price*v_quantity,v_unit_cost);
  END LOOP;
  IF v_items_count=0 THEN RAISE EXCEPTION 'La solicitud no contiene productos'; END IF;
  IF v_lead.coupon_id IS NOT NULL AND v_lead.coupon_redeemed_at IS NULL THEN
    UPDATE public.coupons SET usage_count=usage_count+1,updated_at=now()
      WHERE id=v_lead.coupon_id AND (usage_limit IS NULL OR usage_count<usage_limit);
    IF NOT FOUND THEN RAISE EXCEPTION 'El cupón alcanzó su límite de uso'; END IF;
    UPDATE public.whatsapp_leads SET coupon_redeemed_at=now() WHERE id=p_lead_id;
  END IF;
  RETURN v_sale_id;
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
BEGIN
  IF NOT public.is_laus_admin() THEN RAISE EXCEPTION 'Acceso administrativo requerido'; END IF;
  SELECT * INTO v_order FROM public.purchase_orders WHERE id=p_purchase_order_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'La orden de compra no existe'; END IF;
  IF v_order.status='received' THEN RETURN v_order.id; END IF;
  IF v_order.status='cancelled' THEN RAISE EXCEPTION 'No se puede recibir una orden cancelada'; END IF;
  FOR v_item IN SELECT * FROM public.purchase_order_items WHERE purchase_order_id=p_purchase_order_id FOR UPDATE
  LOOP
    v_quantity := v_item.quantity_ordered-v_item.quantity_received;
    IF v_quantity>0 AND v_item.product_id IS NOT NULL THEN
      INSERT INTO public.inventory AS inv(product_id,variant_id,quantity_on_hand,low_stock_threshold)
        VALUES(v_item.product_id,NULL,v_quantity,0)
        ON CONFLICT (product_id,variant_id) DO UPDATE
        SET quantity_on_hand=inv.quantity_on_hand+EXCLUDED.quantity_on_hand,updated_at=now()
        RETURNING id INTO v_inventory_id;
      INSERT INTO public.inventory_movements(inventory_id,movement_type,quantity_delta,note,actor_user_id)
        VALUES(v_inventory_id,'restock',v_quantity,'Recepción de orden de compra '||v_order.order_number::text,v_order.actor_user_id);
      UPDATE public.purchase_order_items SET quantity_received=quantity_ordered WHERE id=v_item.id;
      v_count := v_count+1;
    END IF;
  END LOOP;
  IF v_count=0 THEN RAISE EXCEPTION 'La orden no tiene productos pendientes de recibir'; END IF;
  UPDATE public.purchase_orders SET status='received',received_at=now(),updated_at=now() WHERE id=p_purchase_order_id;
  RETURN p_purchase_order_id;
END;
$function$;
REVOKE ALL ON FUNCTION public.register_sale_from_lead(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.receive_purchase_order(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.register_sale_from_lead(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.receive_purchase_order(uuid) TO authenticated;
