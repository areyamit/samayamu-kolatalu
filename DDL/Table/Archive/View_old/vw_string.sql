CREATE OR REPLACE VIEW meta.vw_string
AS SELECT s.string_id,
    s.string_num,
    s.logical_delete_ind,
    s.current_version_ind,
    s.first_effective_ts,
    s.last_effective_ts,
    s.group_id,
    s.system_id
   FROM meta.strings s
     JOIN meta.vw_system sys ON s.system_id = sys.system_id
     WHERE s.logical_delete_ind = false AND s.current_version_ind = true;

GRANT SELECT ON TABLE  meta.vw_string TO customer_role;
