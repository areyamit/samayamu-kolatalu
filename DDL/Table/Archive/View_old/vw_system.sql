CREATE OR REPLACE VIEW meta.vw_system
AS SELECT cust.customer_name,
    cust.short_name AS cust_short_name,
    sys.customer_id,
    CURRENT_USER AS "current_user",
    sys.system_id,
    sys.system_name,
    sys.description,
    sys.geo_loc_lat AS location_lat,
    sys.geo_loc_long AS location_long,
    sys.commission_date,
    sys.max_level_num,
    sys.logical_delete_ind,
    sys.current_version_ind,
    sys.first_effective_ts,
    sys.last_effective_ts,
    sys.nameplate_energy
   FROM meta.systems sys
     JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id
     WHERE sys.logical_delete_ind = false AND sys.current_version_ind = true;

 GRANT SELECT ON TABLE  meta.vw_system TO customer_role;
