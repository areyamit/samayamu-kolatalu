-- DROP FUNCTION api.get_group_meta_hierarchy(int4, int4);

CREATE OR REPLACE FUNCTION api.get_group_meta_hierarchy(in_group_id integer, in_system_id integer)
 RETURNS TABLE(system_id integer, group_id integer, l1_group_name text, is_leaf boolean)
 LANGUAGE plpgsql
AS $function$
BEGIN

-- Determine group hierarchy structure based on input parameters
If in_group_id!=0 then 
	RETURN QUERY
	-- Case 1: When specific group ID is provided, get its direct children
	SELECT  ghc.system_id, ghc.group_id ,
	-- Use group type name or default to 'String' if null
	 COALESCE(gt.group_name,'String') as l1_group_name,
	-- Check if current level is the deepest in its system hierarchy
	case when sys.max_level_num  =ghc.level_num then true else false end as is_leaf 
	FROM meta.group_levels ghc
	join meta.systems sys on sys.system_id=ghc.system_id
 	left join meta.group_levels gl on ghc.group_id = gl.parent_group_id   -- Find child groups
 	left JOIN meta.group_types gt ON gl.group_type_id = gt.group_type_id   -- Get child group 
	group by  ghc.system_id, ghc.group_id , l1_group_name,is_leaf
	having ghc.group_id=in_group_id ;  -- Filter for specified group ID
Else 
	-- Case 2: When group_id=0, get root-level groups for the system
	RETURN QUERY
	SELECT  ghc.system_id, ghc.parent_group_id ,  -- Will be NULL/0 for top-level groups
	-- Use current group's type name, default to 'String' if missing
	 COALESCE(gt.group_name,'String') as l1_group_name,
	-- Leaf check relative to system's max depth
	case when sys.max_level_num  =ghc.level_num then true else false end as is_leaf 
	FROM meta.group_levels ghc  
 	join meta.systems sys on sys.system_id=ghc.system_id   -- System constraints
  	JOIN meta.group_types gt ON ghc.group_type_id = gt.group_type_id  -- Current group's type
	group by  ghc.system_id, ghc.parent_group_id , l1_group_name,is_leaf -- Filter by specified system
	having ghc.system_id=in_system_id and ghc.parent_group_id =in_group_id ;   -- parent_group_id=0 for root groups
END If;
 END;
$function$
;


GRANT ALL ON FUNCTION api.get_group_meta_hierarchy(int4, int4) TO customer_role;
