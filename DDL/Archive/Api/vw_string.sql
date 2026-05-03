CREATE OR REPLACE VIEW api.vw_string
AS SELECT st.string_id,
    st.string_num,
    st.cube_id,
    cu.logical_delete_ind,
    cu.current_version_ind,
    cu.first_effective_ts,
    cu.last_effective_ts
   FROM meta.customers c
     JOIN meta.systems s ON c.customer_id = s.customer_id
     JOIN meta.inverters i ON i.system_id = s.system_id
     JOIN meta.blocks b ON b.inverter_id = i.inverter_id
     JOIN meta.cubes cu ON cu.block_id = b.block_id
     JOIN meta.strings st ON st.cube_id = cu.cube_id
  WHERE c.customer_role::text = CURRENT_USER OR (EXISTS ( SELECT 1
           FROM meta.customers c_1
          WHERE c_1.customer_role::text = CURRENT_USER AND c_1.admin_ind = true));
