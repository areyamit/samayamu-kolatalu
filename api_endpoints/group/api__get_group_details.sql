-- DROP FUNCTION api.get_group_details(int4, int4);

CREATE OR REPLACE FUNCTION api.get_group_details(in_group_id integer, in_system_id integer)
 RETURNS TABLE(leaf_group_id integer, system_id integer, level_num integer, group_type_id integer, is_leaf boolean)
 LANGUAGE plpgsql
AS $function$
BEGIN
RETURN QUERY
-- Base CTE case: Start with the input group and determine if leaf node
with recursive all_group_children as (
	select g.group_id, g.system_id, g.parent_group_id, g.level_num,  g.group_type_id,
	-- Determine if current level is the deepest level in its system
	case when s.max_level_num=g.level_num then true else false end as is_leaf  
	from meta.group_levels g
	join meta.vw_system  s on s.system_id = g.system_id  -- Get system hierarchy metadata
	where g.group_id = in_group_id  -- Start from specified input group

	union
	-- Recursive case: Find all child groups in the hierarchy
	select g.group_id, g.system_id, g.parent_group_id, g.level_num, g.group_type_id , 
	case when s.max_level_num=g.level_num then true else false end as is_leaf 
	from meta.group_levels g
	join all_group_children p on p.group_id = g.parent_group_id  -- Recursive join using parent ID
	join meta.vw_system  s on s.system_id = g.system_id
)
-- Final selection of leaf nodes in the hierarchy
select agc.group_id,agc.system_id,agc.level_num,agc.group_type_id,agc.is_leaf 
from all_group_children agc where agc.is_leaf=true;  -- Filter to only return deepest hierarchy nodes

 END;
$function$
;


GRANT ALL ON FUNCTION api.get_group_details(int4, int4) TO customer_role;
