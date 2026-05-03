CREATE OR REPLACE VIEW api.vw_customer
AS SELECT customer_id,
    short_name,
    customer_name,
    customer_role,
    admin_ind,
    logical_delete_ind,
    current_version_ind,
    first_effective_ts,
    last_effective_ts
   FROM meta.customers
  WHERE customer_role::text = CURRENT_USER OR (EXISTS ( SELECT 1 AS count
           FROM meta.customers c
          WHERE c.customer_role::text = CURRENT_USER AND c.admin_ind = true));
