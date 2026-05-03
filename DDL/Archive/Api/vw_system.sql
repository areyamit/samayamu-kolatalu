CREATE OR REPLACE VIEW api.vw_system
AS SELECT c.customer_name,
    c.short_name AS cust_short_name,
    s.customer_id,
    s.system_id,
    s.system_name,
    s.description,
    s.geo_location AS location,
    s.commission_date,
    s.logical_delete_ind,
    s.current_version_ind,
    s.first_effective_ts,
    s.last_effective_ts,
    CURRENT_USER AS "current_user",
    s.nameplate_energy
   FROM meta.customers c
     JOIN meta.systems s ON c.customer_id = s.customer_id
  WHERE c.customer_role::text = CURRENT_USER OR (EXISTS ( SELECT 1
           FROM meta.customers c_1
          WHERE c_1.customer_role::text = CURRENT_USER AND c_1.admin_ind = true));
