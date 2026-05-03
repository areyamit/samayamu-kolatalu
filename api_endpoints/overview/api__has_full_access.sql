-- DROP FUNCTION api.has_full_access();

CREATE OR REPLACE FUNCTION api.has_full_access()
 RETURNS boolean
 LANGUAGE plpgsql
AS $function$
DECLARE
    claims json;
    granularity text;
BEGIN
    BEGIN
        claims := current_setting('request.jwt.claims', true)::json;
        granularity := claims->>'custom:data_granularity';
        RETURN granularity = 'full';
    EXCEPTION WHEN OTHERS THEN
        RETURN false;
    END;
END;
$function$
;

GRANT EXECUTE ON FUNCTION api.has_full_access() TO authenticator;
GRANT EXECUTE ON FUNCTION api.has_full_access() TO customer_role;
