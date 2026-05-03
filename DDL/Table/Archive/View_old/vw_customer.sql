CREATE OR REPLACE VIEW meta.vw_customer
AS SELECT cust.customer_id,
    cust.short_name,
    cust.customer_name,
    cust.logical_delete_ind,
    cust.current_version_ind,
    cust.first_effective_ts,
    cust.last_effective_ts
   FROM meta.customers cust
     JOIN meta.user_customer_access uca ON cust.customer_id = uca.customer_id
     JOIN meta.users usr ON uca.user_id = usr.user_id
    WHERE usr.user_role = CURRENT_USER AND cust.logical_delete_ind = false AND cust.current_version_ind = true;

GRANT SELECT ON TABLE  meta.vw_customer TO customer_role;
