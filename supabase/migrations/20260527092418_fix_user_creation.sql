/*
  # Fix automatic user creation on signup

  1. Problem
    - The tasks table has a foreign key constraint to public.users.id
    - When users sign up through Supabase Auth, they're created in auth.users
    - But no corresponding record is created in public.users
    - This causes task creation to fail with foreign key violation

  2. Solution
    - Create a trigger function that automatically creates a public.users record
    - The trigger runs AFTER INSERT on auth.users table
    - It copies the user's email and display_name from auth.users metadata
    - This ensures the foreign key constraint is satisfied

  3. Security
    - The trigger function is SECURITY DEFINER to allow it to write to public.users
    - It only runs on user signup (INSERT on auth.users)
*/

-- Create function to handle new user signup
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
SECURITY DEFINER SET search_path = public
LANGUAGE plpgsql
AS $$
BEGIN
  INSERT INTO public.users (id, email, display_name, theme)
  VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'display_name', NEW.email),
    'dark'
  );
  RETURN NEW;
EXCEPTION
  WHEN others THEN
    -- Log error but don't fail the signup
    RAISE NOTICE 'Error creating user profile: %', SQLERRM;
    RETURN NEW;
END;
$$;

-- Drop existing trigger if it exists
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;

-- Create trigger for automatic user creation
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_user();

-- Also create a function to manually create user profile for existing users
CREATE OR REPLACE FUNCTION public.ensure_user_profile()
RETURNS void
SECURITY DEFINER SET search_path = public
LANGUAGE plpgsql
AS $$
BEGIN
  INSERT INTO public.users (id, email, display_name, theme)
  SELECT 
    u.id,
    u.email,
    COALESCE(u.raw_user_meta_data->>'display_name', u.email),
    'dark'
  FROM auth.users u
  WHERE NOT EXISTS (
    SELECT 1 FROM public.users p WHERE p.id = u.id
  );
END;
$$;

-- Run the function to create profiles for existing users
SELECT public.ensure_user_profile();