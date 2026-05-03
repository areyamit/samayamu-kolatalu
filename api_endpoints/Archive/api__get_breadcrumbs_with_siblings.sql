-- DROP FUNCTION api.get_breadcrumbs_with_siblings(varchar, int4, int4);

CREATE OR REPLACE FUNCTION api.get_breadcrumbs_with_siblings(in_level character varying, in_id integer, in_pos integer DEFAULT 0)
 RETURNS SETOF json
 LANGUAGE plpgsql
AS $function$ 
	begin 
		if in_level = 'customer' then
			return query
				select json_build_object(
					'id', c.customer_id, 'name', c.customer_name, 'selected', case when c.customer_id = in_id then 1 else 0 end)
				FROM api.vw_customer c where c.customer_id = in_id;
		end if;

		if in_level = 'system' then
			return query
				with parent_customer as (
					select customer_id from api.vw_system where system_id=in_id
				),
				system_list as (
					select c.customer_id, json_agg(json_build_object(
																'id', c.system_id,
																'name', c.system_name,
																'selected', case when c.system_id = in_id then 1 else 0 end
															)) as system_obj
					from api.vw_system c
					join parent_customer b on b.customer_id = c.customer_id
					group by c.customer_id
				)
				select json_build_object(
					'id', c.customer_id, 
					'name', c.customer_name,
					'systems', s.system_obj
		        )
				FROM system_list s
				JOIN api.vw_customer c ON c.customer_id = s.customer_id;
		end if;

		if in_level = 'inverter' then
			return query
		       with parent_system as (
		       		select system_id from api.vw_inverter where inverter_id = in_id
		       ),
				inverter_list as (
					select c.system_id, json_agg(json_build_object(
																'id', c.inverter_id,
																'num', c.inverter_num,
																'selected', case when c.inverter_id = in_id then 1 else 0 end
															)) as inverter_obj
					from api.vw_inverter c
					join parent_system b on b.system_id = c.system_id
					group by c.system_id
				)

				select json_build_object(
					'id', c.customer_id, 
					'name', c.customer_name,
					'systems', json_build_object(
                        'id', s.system_id,
                        'name', s.system_name,
						'inverters', ps.inverter_obj
					)
                )
				FROM inverter_list ps
				JOIN api.vw_system s ON s.system_id = ps.system_id 
				JOIN api.vw_customer c ON c.customer_id = s.customer_id;
		end if;

		if in_level = 'block' then
			return query
		       with parent_inverter as (
		       		select inverter_id from api.vw_block where block_id = in_id
		       ),
				block_list as (
					select c.inverter_id, json_agg(json_build_object(
																'id', c.block_id,
																'num', c.block_num,
																'selected', case when c.block_id = in_id then 1 else 0 end
															)) as block_obj
					from api.vw_block c
					join parent_inverter b on b.inverter_id = c.inverter_id
					group by c.inverter_id
				)

				select json_build_object(
					'id', c.customer_id, 
					'name', c.customer_name,
					'systems', json_build_object(
                        'id', s.system_id,
                        'name', s.system_name,
						'inverters', json_build_object(
							'id', i.inverter_id,
	                        'num', i.inverter_num,
							'blocks', pai.block_obj
						)
					)
                )
				FROM block_list pai
				JOIN api.vw_inverter i ON i.inverter_id = pai.inverter_id
				JOIN api.vw_system s ON s.system_id = i.system_id
				JOIN api.vw_customer c ON c.customer_id = s.customer_id;
		end if;

		if in_level = 'cube' then
			return query
		       with parent_block as (
		       		select block_id from api.vw_cube where cube_id = in_id
		       ),
				cube_list as (
					select c.block_id, json_agg(json_build_object(
																'id', c.cube_id,
																'num', c.cube_num,
																'selected', case when c.cube_id = in_id then 1 else 0 end
															)) as cube_obj
					from api.vw_cube c
					join parent_block b on b.block_id = c.block_id
					group by c.block_id
				)

				select json_build_object(
					'id', c.customer_id, 
					'name', c.customer_name,
					'systems', json_build_object(
                        'id', s.system_id,
                        'name', s.system_name,
						'inverters', json_build_object(
							'id', i.inverter_id,
	                        'num', i.inverter_num,
							'blocks', json_build_object(
								'id', b.block_id,
								'num', b.block_num,
								'cubes', cb.cube_obj
							)
						)
					)
                )
				FROM cube_list cb
				JOIN api.vw_block b ON b.block_id = cb.block_id
				JOIN api.vw_inverter i ON i.inverter_id = b.inverter_id
				JOIN api.vw_system s ON s.system_id = i.system_id
				JOIN api.vw_customer c ON c.customer_id = s.customer_id;
		end if;


		if in_level = 'string' then
			return query
		       with parent_cube as (
		       		select cube_id from api.vw_string where string_id = in_id
		       ),
				string_list as (
					select s.cube_id, json_agg(json_build_object(
																'id', s.string_id,
																'num', s.string_num,
																'selected', case when s.string_id = in_id then 1 else 0 end
															)) as string_obj
					from api.vw_string s
					join parent_cube c on c.cube_id = s.cube_id
					group by s.cube_id
				)

				select json_build_object(
					'id', c.customer_id, 
					'name', c.customer_name,
					'systems', json_build_object(
                        'id', s.system_id,
                        'name', s.system_name,
						'inverters', json_build_object(
							'id', i.inverter_id,
	                        'num', i.inverter_num,
							'blocks', json_build_object(
								'id', b.block_id,
								'num', b.block_num,
								'cubes', json_build_object(
									'id', cb.cube_id,
									'num', cb.cube_num,
									'strings', pai.string_obj
								)
							)
						)
					)
                )
				FROM string_list pai
				JOIN api.vw_cube cb ON cb.cube_id = pai.cube_id
				JOIN api.vw_block b ON b.block_id = cb.block_id
				JOIN api.vw_inverter i ON i.inverter_id = b.inverter_id
				JOIN api.vw_system s ON s.system_id = i.system_id
				JOIN api.vw_customer c ON c.customer_id = s.customer_id;
		end if;

		if in_level = 'pbu' then
			return query
				with pbu_list as (
					select in_id as string_id, json_agg(json_build_object(
																'id', pai.num,
																'num', pai.num,
																'selected', case when pai.num = in_pos then 1 else 0 end
															)) as pbu_obj
					from (
						select generate_series as num, 'pbu' || generate_series as name from generate_series(1,28)
					) pai
				)
				select json_build_object(
					'id', c.customer_id, 
					'name', c.customer_name,
					'systems', json_build_object(
                        'id', s.system_id,
                        'name', s.system_name,
						'inverters', json_build_object(
							'id', i.inverter_id,
	                        'num', i.inverter_num,
							'blocks', json_build_object(
								'id', b.block_id,
								'num', b.block_num,
								'cubes', json_build_object(
									'id', cb.cube_id,
									'num', cb.cube_num,
									'strings', json_build_object(
										'id', st.string_id,
										'num', st.string_num,
										'pbus', pai.pbu_obj
									)
								)
							)
						)
					)
                )
				FROM pbu_list pai
				JOIN api.vw_string st ON st.string_id = in_id and st.string_id =  pai.string_id
				JOIN api.vw_cube cb ON cb.cube_id = st.cube_id
				JOIN api.vw_block b ON b.block_id = cb.block_id
				JOIN api.vw_inverter i ON i.inverter_id = b.inverter_id
				JOIN api.vw_system s ON s.system_id = i.system_id
				JOIN api.vw_customer c ON c.customer_id = s.customer_id;
		end if;

	end;
$function$
;
