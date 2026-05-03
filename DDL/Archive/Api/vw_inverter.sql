CREATE OR REPLACE VIEW api.vw_inverter
AS SELECT i.inverter_id,
    i.inverter_num,
    i.system_id,
    i.first_effective_ts,
    i.last_effective_ts,
    i.current_version_ind,
    i.logical_delete_ind,
    it.manufacturer,
    it.comments AS comment
   FROM meta.customers c
     JOIN meta.systems s ON c.customer_id = s.customer_id
     JOIN meta.inverters i ON i.system_id = s.system_id
     JOIN meta.inverter_type it ON it.inverter_type_id = i.inverter_type_id
  WHERE c.customer_role::text = CURRENT_USER OR (EXISTS ( SELECT 1
           FROM meta.customers c_1
          WHERE c_1.customer_role::text = CURRENT_USER AND c_1.admin_ind = true));
