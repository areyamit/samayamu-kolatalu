-- DROP FUNCTION api.get_group_hierarchy(int4, int4);

CREATE OR REPLACE FUNCTION api.get_group_hierarchy(in_group_id integer, in_system_id integer)
 RETURNS TABLE(leaf_group_id integer, system_id integer, group_id integer, l1_group_name text, l1_group_instance text, l1_group_id integer, l2_group_name text, l2_group_instance text, l2_group_id integer, is_leaf boolean)
 LANGUAGE plpgsql
AS $function$
BEGIN
RETURN QUERY
-- Recursive CTE to build a hierarchical tree from leaf nodes up to specified parent group
WITH RECURSIVE group_hierarchy AS (  
	-- Base case: Start with leaf nodes (deepest level groups)  
    SELECT 
        gl.group_id AS leaf_group_id,gl.system_id,gl.parent_group_id as group_id,gl.group_type_id,  -- Immediate parent of leaf
        gt.group_name AS l1_group_name,gl.group_id AS l1_group_id,gl.group_instance_label AS l1_group_instance,   -- First level above leaf
        NULL::TEXT AS l2_group_name, NULL::INTEGER AS l2_group_id  ,NULL::TEXT AS l2_group_instance  ,  -- Initialize upper levels as null
		-- Flag true if current level is at max_depth-1 (direct parent of leaves)
		case when sys.max_level_num - 1= gl.level_num -1 then true else false end as is_leaf      
    FROM meta.group_levels gl
    JOIN meta.group_types gt ON gl.group_type_id = gt.group_type_id  
    join meta.vw_system  sys on sys.system_id = gl.system_id
    WHERE gl.level_num = sys.max_level_num and gl.system_id=in_system_id -- Filter for specific system

    UNION ALL

    SELECT 
        gh.leaf_group_id, gl.system_id, gl.parent_group_id as group_id,gl.group_type_id,  -- Preserve original leaf ID through recursion
        gt.group_name AS l1_group_name,gl.group_id AS l1_group_id,gl.group_instance_label AS l1_group_instance,  -- Current level becomes new L1
        gh.l1_group_name AS l2_group_name,gh.l1_group_id AS l2_group_id,gh.l1_group_instance AS l2_group_instance,   -- Previous L1 moves to L2
		-- Check if new level is at max_depth-1 for current system
		case when sys.max_level_num -1 =gl.level_num -1 then true else false end as is_leaf 
    FROM meta.group_levels gl
    JOIN group_hierarchy gh ON gh.group_id = gl.group_id  
    JOIN meta.group_types gt ON gl.group_type_id = gt.group_type_id 
    join meta.vw_system  sys on sys.system_id = gh.system_id
    WHERE gl.group_id <> in_group_id and gh.system_id=in_system_id  -- Stop recursion when reaching target group
)
-- Final selection of hierarchy chains ending at specified group
SELECT ghc.leaf_group_id, ghc.system_id, ghc.group_id , ghc.l1_group_name ,ghc.l1_group_instance, ghc.l1_group_id,
		ghc.l2_group_name,ghc.l2_group_instance, ghc.l2_group_id ,ghc.is_leaf
FROM group_hierarchy ghc
where ghc.group_id=in_group_id;  -- Filter for hierarchy paths ending at target group

 END;
$function$
;


GRANT ALL ON FUNCTION api.get_group_hierarchy(int4, int4) TO customer_role;
