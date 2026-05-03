CREATE OR REPLACE FUNCTION api.get_breadcrumbs(in_level character varying, in_id integer, in_pos integer DEFAULT 0)
 RETURNS SETOF json
 LANGUAGE plpgsql
AS $function$
BEGIN
	-- Check if the requested level is 'customer'
    IF in_level = 'customer' THEN
	-- Customer level: Returns basic customer information as JSON
        RETURN QUERY
        SELECT json_build_object(
            'id', c.customer_id, 
            'name', c.customer_name
        )
        FROM meta.vw_customer c 
        WHERE c.customer_id = in_id;  -- Filter by provided customer ID
    END IF;

	-- Check if the requested level is 'system'
    IF in_level = 'system' THEN
	-- System level: Returns customer info with nested system information
        RETURN QUERY
        SELECT json_build_object(
            'id', c.customer_id, 
            'name', c.customer_name,
            'systems', json_build_object(  -- Nested system object
                'id', s.system_id,
                'name', s.system_name
            )
        )
        FROM meta.vw_system s
        JOIN meta.vw_customer c ON c.customer_id = s.customer_id 
        WHERE s.system_id = in_id;  -- Filter by provided system ID
    END IF;

	-- Check if the requested level is 'group'
    IF in_level = 'group' THEN
	-- Group level: Returns hierarchical group structure using recursive CTE
        RETURN QUERY
        WITH RECURSIVE hierarchy AS (
			-- Anchor member: Get starting group (base case of recursion)
            SELECT 
                g.group_id,
                g.system_id,
                g.parent_group_id,
                g.group_instance_label AS name,
                gt.group_type_id,
                rtrim(gt.group_name,'s') as group_name,
                g.level_num
            FROM meta.group_levels g
            JOIN meta.systems s ON g.system_id = s.system_id
            JOIN meta.group_types gt ON g.group_type_id = gt.group_type_id
            WHERE g.group_id = in_id  -- Start from specified group ID

            UNION ALL
			-- Recursive member: Traverse up the hierarchy through parent groups
            SELECT
                g.group_id,
                g.system_id,
                g.parent_group_id,
                g.group_instance_label AS name,
                gt.group_type_id,
                rtrim(gt.group_name,'s') as group_name,
                g.level_num
            FROM meta.group_levels g
            JOIN meta.group_types gt ON g.group_type_id = gt.group_type_id
            JOIN hierarchy h ON g.group_id = h.parent_group_id  -- Recursive join
        )
		-- Build nested JSON structure with aggregated groups
        SELECT json_build_object(
            'id', c.customer_id,
            'name', c.customer_name,
            'systems', json_build_object(
                'id', s.system_id,
                'name', s.system_name,
                'groups', json_agg(   -- Aggregate all groups into JSON array
                    json_build_object(
                        'id', h.group_id,
                        'name', h.name,
                        'type', h.group_name,
                        'is_leaf', CASE WHEN s.max_level_num = h.level_num THEN TRUE ELSE FALSE END
                    ) ORDER BY h.level_num   -- Maintain hierarchy order
                )
            )
        )
        FROM hierarchy h
        JOIN meta.systems s ON s.system_id = h.system_id
        JOIN meta.customers c ON c.customer_id = s.customer_id
        GROUP BY c.customer_id, c.customer_name, s.system_id, s.system_name;
    END IF;

	-- Check if the requested level is 'string'
    IF in_level = 'string' THEN
	 -- String level: Returns group hierarchy with string information
        RETURN QUERY
        WITH RECURSIVE hierarchy AS (
				-- Start from string level and traverse group hierarchy upwards
                SELECT
                    g.group_id,
                    g.system_id,
                    g.parent_group_id,
                    g.group_instance_label AS name,
                    gt.group_type_id,
                    rtrim(gt.group_name,'s') as group_name,
                    g.level_num
                FROM meta.strings st
                JOIN meta.group_levels g ON st.group_id = g.group_id
                JOIN meta.systems s ON g.system_id = s.system_id
                JOIN meta.group_types gt ON g.group_type_id = gt.group_type_id
                WHERE st.string_id = in_id  -- Filtering on given string_id

                UNION ALL
				-- Recursive parent group traversal (same as group level)
                SELECT
                    g.group_id,
                    g.system_id,
                    g.parent_group_id,
                    g.group_instance_label AS name,
                    gt.group_type_id,
                    rtrim(gt.group_name,'s') as group_name,
                    g.level_num
                FROM meta.group_levels g
                JOIN meta.group_types gt ON g.group_type_id = gt.group_type_id
                JOIN hierarchy h ON g.group_id = h.parent_group_id
            )
		-- Build JSON with string details in leaf nodes
        SELECT json_build_object(
                'id', c.customer_id,
                'name', c.customer_name,
                'systems', json_build_object(
                    'id', s.system_id,
                    'name', s.system_name,
                    'groups', json_agg(
						-- Add string information to leaf nodes
                        CASE
                            WHEN s.max_level_num = h.level_num THEN
                                json_build_object(
                                    'id', h.group_id,
                                    'name', h.name,
                                    'type', h.group_name,
                                    'is_leaf', true,
									-- Subquery for associated strings
                                    'strings', (SELECT json_agg(json_build_object('id', st.string_id, 'num', st.string_num))
                                                FROM meta.strings st
                                                WHERE st.group_id = h.group_id AND st.string_id = in_id)
                                )
                            ELSE
                                json_build_object(
                                    'id', h.group_id,
                                    'name', h.name,
                                    'type', h.group_name,
                                    'is_leaf', false
                                )
                        END ORDER BY h.level_num
                    )
                )
            )
        FROM hierarchy h
        JOIN meta.systems s ON s.system_id = h.system_id
        JOIN meta.customers c ON c.customer_id = s.customer_id
        GROUP BY c.customer_id, c.customer_name, s.system_id, s.system_name;
    END IF;

	-- Check if the requested level is 'pbu'
    IF in_level = 'pbu' THEN
		-- PBU level: Similar to string level but adds PBU position information
        RETURN QUERY
        WITH RECURSIVE hierarchy AS (
		-- Same hierarchy traversal as string level
                SELECT
                    g.group_id,
                    g.system_id,
                    g.parent_group_id,
                    g.group_instance_label AS name,
                    gt.group_type_id,
                    rtrim(gt.group_name,'s') as group_name,
                    g.level_num
                FROM meta.strings st
                JOIN meta.group_levels g ON st.group_id = g.group_id
                JOIN meta.systems s ON g.system_id = s.system_id
                JOIN meta.group_types gt ON g.group_type_id = gt.group_type_id
                WHERE st.string_id = in_id  -- Filtering on given string_id

                UNION ALL
				-- Recursive parent group traversal
                SELECT
                    g.group_id,
                    g.system_id,
                    g.parent_group_id,
                    g.group_instance_label AS name,
                    gt.group_type_id,
                    rtrim(gt.group_name,'s') as group_name,
                    g.level_num
                FROM meta.group_levels g
                JOIN meta.group_types gt ON g.group_type_id = gt.group_type_id
                JOIN hierarchy h ON g.group_id = h.parent_group_id
            )
		-- Build JSON with PBU position information in leaf nodes
        SELECT json_build_object(
                'id', c.customer_id,
                'name', c.customer_name,
                'systems', json_build_object(
                    'id', s.system_id,
                    'name', s.system_name,
                    'groups', json_agg(
                        CASE
                            WHEN s.max_level_num = h.level_num THEN
                                json_build_object(
                                    'id', h.group_id,
                                    'name', h.name,
                                    'type', h.group_name,
                                    'is_leaf', true,
                                    'strings', (SELECT json_agg(json_build_object('id', st.string_id, 'num', st.string_num))
                                                FROM meta.strings st
                                                WHERE st.group_id = h.group_id AND st.string_id = in_id),
                                    'pbus', json_build_object('num', in_pos)
                                )
                            ELSE
                                json_build_object(
                                    'id', h.group_id,
                                    'name', h.name,
                                    'type', h.group_name,
                                    'is_leaf', false
                                )
                        END ORDER BY h.level_num
                    )
                )
            )
        FROM hierarchy h
        JOIN meta.systems s ON s.system_id = h.system_id
        JOIN meta.customers c ON c.customer_id = s.customer_id
        GROUP BY c.customer_id, c.customer_name, s.system_id, s.system_name;
    END IF;
END;
$function$
;


GRANT ALL ON FUNCTION api.get_breadcrumbs(varchar, int4, int4) TO customer_role;
