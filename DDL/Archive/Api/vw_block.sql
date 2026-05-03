CREATE OR REPLACE VIEW api.vw_block
AS SELECT b.block_id,
    b.block_num,
    b.inverter_id,
    b.block_controller_serial,
    b.logical_delete_ind,
    b.current_version_ind,
    b.first_effective_ts,
    b.last_effective_ts
   FROM meta.customers c
     JOIN meta.systems s ON c.customer_id = s.customer_id
     JOIN meta.inverters i ON i.system_id = s.system_id
     JOIN meta.blocks b ON b.inverter_id = i.inverter_id
  WHERE c.customer_role::text = CURRENT_USER OR (EXISTS ( SELECT 1
           FROM meta.customers c_1
          WHERE c_1.customer_role::text = CURRENT_USER AND c_1.admin_ind = true));
