/*
  # Fix Security Issues with SECURITY DEFINER Functions

  1. Security Issues
    - Both `handle_new_user()` and `ensure_user_profile()` are SECURITY DEFINER functions
    - They can be executed by `anon` and `authenticated` roles via REST API
    - This is a security risk as they have elevated privileges

  2. Solution
    - Revoke EXECUTE permissions from PUBLIC (which includes anon and authenticated)
    - These functions should only be called by:
      - The trigger on auth.users table (handle_new_user)
      - Superuser/admin (ensure_user_profile for manual fixes)
    - They should NOT be callable via REST API

  3. Security Impact
    - handle_new_user() is a trigger function, doesn't need direct execution
    - ensure_user_profile() is for admin use only, shouldn't be publicly accessible
*/

-- Revoke all permissions from public role
REVOKE ALL ON FUNCTION public.handle_new_user() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.ensure_user_profile() FROM PUBLIC;

-- Revoke from specific roles as well (belt and suspenders)
REVOKE ALL ON FUNCTION public.handle_new_user() FROM anon;
REVOKE ALL ON FUNCTION public.handle_new_user() FROM authenticated;
REVOKE ALL ON FUNCTION public.ensure_user_profile() FROM anon;
REVOKE ALL ON FUNCTION public.ensure_user_profile() FROM authenticated;

-- Grant execute only to postgres superuser (optional, usually has it by default)
-- This ensures the functions can still be called manually if needed
GRANT EXECUTE ON FUNCTION public.ensure_user_profile() TO postgres;