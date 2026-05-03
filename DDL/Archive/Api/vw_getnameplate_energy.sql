CREATE OR REPLACE VIEW api.vw_getnameplate_energy
AS SELECT sum(s.nameplate_energy) AS total_nameplateenergy
   FROM meta.systems s
     JOIN meta.customers c ON c.customer_id = s.customer_id
  WHERE c.customer_role::text = CURRENT_USER OR (EXISTS ( SELECT 1
           FROM meta.customers c_1
          WHERE c_1.customer_role::text = CURRENT_USER AND c_1.admin_ind = true));
