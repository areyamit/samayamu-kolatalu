-- GENERATED from release/V43.txt. Do not edit it manually.

-- >>> DDL/View/Meta/vw_system.sql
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
    sys.last_effective_ts,
    sys.nameplate_energy,
    sys.site_id,
    sys.country,
    sys.state
    FROM meta.systems sys
    JOIN meta.vw_customer cust ON sys.customer_id = cust.customer_id
    WHERE sys.logical_delete_ind = false;

 GRANT SELECT ON TABLE  meta.vw_system TO customer_role;
