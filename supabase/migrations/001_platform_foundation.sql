-- =====================================================
-- CafeMenu Commercial
-- Migration 001: Platform Foundation
-- Section 1: Extensions and Core Business Structure
-- =====================================================

create extension if not exists pgcrypto;

-- Business types supported by the platform
create type public.business_type as enum (
  'cafe',
  'restaurant',
  'hotel',
  'mixed'
);

-- Business approval status
create type public.business_status as enum (
  'pending',
  'approved',
  'rejected',
  'suspended'
);

-- Main businesses table
create table public.businesses (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique,
  business_type public.business_type not null,
  status public.business_status not null default 'pending',
  description text default '',
  email text,
  phone text,
  address text,
  country text not null default 'Ethiopia',
  currency text not null default 'ETB',
  timezone text not null default 'Africa/Addis_Ababa',
  logo_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Business branches
create table public.branches (
  id uuid primary key default gen_random_uuid(),
  business_id uuid not null
    references public.businesses(id) on delete cascade,
  name text not null,
  code text,
  address text,
  phone text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (business_id, code)
);

create index branches_business_idx
  on public.branches(business_id);

-- =====================================================
-- END SECTION 1
-- =====================================================

-- =====================================================
-- SECTION 2: USER ACCOUNTS AND STAFF MEMBERSHIPS
-- =====================================================

-- Individual user profiles linked to Supabase Auth
create table public.user_profiles (
  user_id uuid primary key
    references auth.users(id) on delete cascade,
  full_name text not null,
  phone text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Platform administrators
-- Accounts must be assigned manually by a trusted administrator.
create table public.platform_admins (
  user_id uuid primary key
    references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

-- Staff roles within a business
create type public.staff_role as enum (
  'owner',
  'manager',
  'cashier',
  'waiter',
  'kitchen_staff',
  'receptionist',
  'accountant',
  'inventory_manager'
);

-- Individual business memberships
create table public.business_memberships (
  id uuid primary key default gen_random_uuid(),
  business_id uuid not null
    references public.businesses(id) on delete cascade,
  user_id uuid not null
    references auth.users(id) on delete cascade,
  role public.staff_role not null,
  is_active boolean not null default true,
  joined_at timestamptz not null default now(),
  unique (business_id, user_id)
);

-- Assign staff to specific branches
create table public.branch_memberships (
  branch_id uuid not null
    references public.branches(id) on delete cascade,
  membership_id uuid not null
    references public.business_memberships(id) on delete cascade,
  assigned_at timestamptz not null default now(),
  primary key (branch_id, membership_id)
);

-- Indexes for faster account and membership lookups
create index user_profiles_phone_idx
  on public.user_profiles(phone);

create index business_memberships_user_idx
  on public.business_memberships(user_id);

create index business_memberships_business_idx
  on public.business_memberships(business_id);

create index branch_memberships_membership_idx
  on public.branch_memberships(membership_id);

-- =====================================================
-- END SECTION 2
-- =====================================================


-- =====================================================
-- SECTION 3: ROLES, PERMISSIONS AND ACCESS CONTROL
-- =====================================================

-- Central permission catalog
create table public.permissions (
  permission_key text primary key,
  description text not null
);

-- Permissions assigned to each business role
create table public.role_permissions (
  role public.staff_role not null,
  permission_key text not null
    references public.permissions(permission_key) on delete cascade,
  primary key (role, permission_key)
);

-- Register platform permissions
insert into public.permissions (permission_key, description) values
  ('business.manage', 'Manage business profile and settings'),
  ('branches.manage', 'Create and manage business branches'),
  ('staff.manage', 'Manage staff accounts and memberships'),
  ('menu.manage', 'Manage menu categories and products'),
  ('tables.manage', 'Manage tables and table QR codes'),
  ('orders.view', 'View customer orders'),
  ('orders.manage', 'Manage order workflow'),
  ('payments.view', 'View payment records'),
  ('payments.manage', 'Process and manage payments'),
  ('shifts.manage', 'Open, close and manage cashier shifts'),
  ('reports.view', 'View business reports'),
  ('hotel.manage', 'Manage rooms, guests and reservations'),
  ('inventory.manage', 'Manage inventory and stock movements'),
  ('expenses.manage', 'Manage business expenses'),
  ('accounting.view', 'View accounting and financial records');

-- Owners receive every business permission.
insert into public.role_permissions (role, permission_key)
select 'owner'::public.staff_role, permission_key
from public.permissions;

-- Manager permissions
insert into public.role_permissions (role, permission_key) values
  ('manager', 'business.manage'),
  ('manager', 'branches.manage'),
  ('manager', 'staff.manage'),
  ('manager', 'menu.manage'),
  ('manager', 'tables.manage'),
  ('manager', 'orders.view'),
  ('manager', 'orders.manage'),
  ('manager', 'payments.view'),
  ('manager', 'payments.manage'),
  ('manager', 'shifts.manage'),
  ('manager', 'reports.view'),
  ('manager', 'hotel.manage'),
  ('manager', 'inventory.manage'),
  ('manager', 'expenses.manage'),
  ('manager', 'accounting.view');

-- Cashier permissions
insert into public.role_permissions (role, permission_key) values
  ('cashier', 'orders.view'),
  ('cashier', 'payments.view'),
  ('cashier', 'payments.manage'),
  ('cashier', 'shifts.manage');

-- Waiter permissions
insert into public.role_permissions (role, permission_key) values
  ('waiter', 'tables.manage'),
  ('waiter', 'orders.view'),
  ('waiter', 'orders.manage');

-- Kitchen staff permissions
insert into public.role_permissions (role, permission_key) values
  ('kitchen_staff', 'orders.view'),
  ('kitchen_staff', 'orders.manage');

-- Receptionist permissions
insert into public.role_permissions (role, permission_key) values
  ('receptionist', 'hotel.manage'),
  ('receptionist', 'payments.view');

-- Accountant permissions
insert into public.role_permissions (role, permission_key) values
  ('accountant', 'payments.view'),
  ('accountant', 'reports.view'),
  ('accountant', 'expenses.manage'),
  ('accountant', 'accounting.view');

-- Inventory manager permissions
insert into public.role_permissions (role, permission_key) values
  ('inventory_manager', 'inventory.manage');

-- =====================================================
-- END SECTION 3
-- =====================================================


-- =====================================================
-- SECTION 4: BUSINESS APPLICATIONS AND MODULE ACTIVATION
-- =====================================================

-- Business registration applications
create table public.business_applications (
  id uuid primary key default gen_random_uuid(),
  business_id uuid not null unique
    references public.businesses(id) on delete cascade,
  submitted_by uuid not null
    references auth.users(id),
  application_status text not null default 'pending'
    check (application_status in (
      'pending',
      'approved',
      'rejected'
    )),
  submitted_at timestamptz not null default now(),
  reviewed_by uuid
    references public.platform_admins(user_id),
  reviewed_at timestamptz,
  review_notes text,
  check (
    (application_status = 'pending'
      and reviewed_by is null
      and reviewed_at is null)
    or
    (application_status in ('approved', 'rejected')
      and reviewed_by is not null
      and reviewed_at is not null)
  )
);

create index business_applications_status_idx
  on public.business_applications(application_status);

create index business_applications_submitted_by_idx
  on public.business_applications(submitted_by);

-- Available platform modules
create table public.modules (
  module_key text primary key,
  module_name text not null,
  description text,
  is_available boolean not null default true,
  created_at timestamptz not null default now()
);

-- Modules activated for each business
create table public.business_modules (
  id uuid primary key default gen_random_uuid(),
  business_id uuid not null
    references public.businesses(id) on delete cascade,
  module_key text not null
    references public.modules(module_key),
  is_enabled boolean not null default false,
  activated_at timestamptz,
  activated_by uuid
    references public.platform_admins(user_id),
  unique (business_id, module_key)
);

create index business_modules_business_idx
  on public.business_modules(business_id);

-- Register available CafeMenu modules
insert into public.modules
  (module_key, module_name, description)
values
  ('menu', 'Digital Menu',
   'Menu categories, products, pricing and QR menus'),
  ('orders', 'Order Management',
   'Customer orders and kitchen workflow'),
  ('tables', 'Table Management',
   'Restaurant tables and table-specific QR codes'),
  ('pos', 'Point of Sale',
   'Cashier operations and point of sale'),
  ('payments', 'Payment Management',
   'Customer payment records and payment processing'),
  ('shifts', 'Staff Shifts',
   'Cashier shifts, closing reports and cash handovers'),
  ('hotel', 'Hotel Management',
   'Rooms, guests, reservations and reception'),
  ('inventory', 'Inventory Management',
   'Stock, suppliers and inventory movements'),
  ('expenses', 'Expense Management',
   'Business expenses and expense reporting'),
  ('accounting', 'Financial Management',
   'Financial records and accounting reports');

-- =====================================================
-- END SECTION 4
-- =====================================================


-- =====================================================
-- SECTION 5: DATABASE SECURITY AND ACCESS CONTROL
-- PART 1: SECURITY HELPER FUNCTIONS
-- =====================================================

-- Check whether the current user is a platform administrator.
create or replace function public.is_platform_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.platform_admins
    where user_id = auth.uid()
  );
$$;

-- Check active membership in a business.
create or replace function public.is_business_member(
  target_business_id uuid
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.business_memberships
    where business_id = target_business_id
      and user_id = auth.uid()
      and is_active = true
  );
$$;

-- Check whether the current user has a specific permission.
create or replace function public.has_business_permission(
  target_business_id uuid,
  required_permission text
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.business_memberships bm
    join public.role_permissions rp
      on rp.role = bm.role
    where bm.business_id = target_business_id
      and bm.user_id = auth.uid()
      and bm.is_active = true
      and rp.permission_key = required_permission
  );
$$;

-- Restrict direct execution to authenticated users.
revoke all on function public.is_platform_admin()
  from public, anon;

revoke all on function public.is_business_member(uuid)
  from public, anon;

revoke all on function public.has_business_permission(uuid, text)
  from public, anon;

grant execute on function public.is_platform_admin()
  to authenticated;

grant execute on function public.is_business_member(uuid)
  to authenticated;

grant execute on function public.has_business_permission(uuid, text)
  to authenticated;

-- =====================================================
-- END SECTION 5 PART 1
-- =====================================================


-- =====================================================

-- =====================================================
-- SECTION 5: PART 2
-- ENABLE ROW LEVEL SECURITY
-- =====================================================

alter table public.businesses enable row level security;
alter table public.branches enable row level security;
alter table public.user_profiles enable row level security;
alter table public.platform_admins enable row level security;
alter table public.business_memberships enable row level security;
alter table public.branch_memberships enable row level security;
alter table public.permissions enable row level security;
alter table public.role_permissions enable row level security;
alter table public.business_applications enable row level security;
alter table public.modules enable row level security;
alter table public.business_modules enable row level security;

-- =====================================================
-- END SECTION 5 PART 2
-- =====================================================
-- =====================================================

-- =====================================================
-- SECTION 5: PART 3
-- GROUP 1: USER PROFILE POLICIES
-- =====================================================

-- Users can view their own profiles.
create policy "users read own profile"
on public.user_profiles
for select
to authenticated
using (
  user_id = auth.uid()
  or public.is_platform_admin()
);

-- Users can create their own profiles.
create policy "users create own profile"
on public.user_profiles
for insert
to authenticated
with check (
  user_id = auth.uid()
);

-- Users can update their own profiles.
create policy "users update own profile"
on public.user_profiles
for update
to authenticated
using (
  user_id = auth.uid()
)
with check (
  user_id = auth.uid()
);

-- =====================================================
-- END GROUP 1
-- =====================================================


-- =====================================================
-- GROUP 2: PLATFORM ADMIN SECURITY
-- =====================================================

-- Only existing platform administrators can view
-- the platform administrator list.
create policy "platform admins read admin list"
on public.platform_admins
for select
to authenticated
using (
  public.is_platform_admin()
);

-- No client-side INSERT, UPDATE or DELETE policies.
-- Platform administrator accounts are assigned only
-- through a trusted administrative process.

-- =====================================================
-- END GROUP 2
-- =====================================================


-- =====================================================
-- GROUP 3: BUSINESS ACCESS POLICIES
-- =====================================================

-- Platform administrators and active business
-- members can view authorized business records.
create policy "authorized users read businesses"
on public.businesses
for select
to authenticated
using (
  public.is_platform_admin()
  or public.is_business_member(id)
);

-- =====================================================
-- END GROUP 3
-- =====================================================


-- =====================================================
-- BRANCH READ ACCESS
-- =====================================================

create policy "authorized users read branches"
on public.branches
for select
to authenticated
using (
  public.is_platform_admin()
  or public.is_business_member(business_id)
);

-- =====================================================
-- END BRANCH READ ACCESS
-- =====================================================


-- =====================================================
-- BRANCH MANAGEMENT POLICIES
-- =====================================================

create policy "authorized users create branches"
on public.branches
for insert
to authenticated
with check (
  public.is_platform_admin()
  or public.has_business_permission(
    business_id,
    'branches.manage'
  )
);

create policy "authorized users update branches"
on public.branches
for update
to authenticated
using (
  public.is_platform_admin()
  or public.has_business_permission(
    business_id,
    'branches.manage'
  )
)
with check (
  public.is_platform_admin()
  or public.has_business_permission(
    business_id,
    'branches.manage'
  )
);

create policy "authorized users delete branches"
on public.branches
for delete
to authenticated
using (
  public.is_platform_admin()
  or public.has_business_permission(
    business_id,
    'branches.manage'
  )
);

-- =====================================================
-- END BRANCH MANAGEMENT POLICIES
-- =====================================================


-- =====================================================
-- GROUP 4: BUSINESS MEMBERSHIP READ POLICIES
-- =====================================================

create policy "users read own business memberships"
on public.business_memberships
for select
to authenticated
using (
  user_id = auth.uid()
  or public.is_platform_admin()
  or public.has_business_permission(
    business_id,
    'staff.manage'
  )
);

-- No direct client-side INSERT, UPDATE or DELETE
-- policies for business memberships.
-- Staff changes will use controlled operations.

-- =====================================================
-- END GROUP 4
-- =====================================================


-- =====================================================
-- GROUP 5: BRANCH MEMBERSHIP READ POLICY
-- =====================================================

create policy "authorized users read branch memberships"
on public.branch_memberships
for select
to authenticated
using (
  public.is_platform_admin()
  or exists (
    select 1
    from public.business_memberships bm
    where bm.id = membership_id
      and (
        bm.user_id = auth.uid()
        or public.has_business_permission(
          bm.business_id,
          'staff.manage'
        )
      )
  )
);

-- Branch membership changes will use controlled
-- operations to prevent unauthorized assignments.

-- =====================================================
-- END GROUP 5
-- =====================================================


-- =====================================================
-- GROUP 6: PERMISSIONS CATALOG READ POLICIES
-- =====================================================

create policy "authenticated users read permissions"
on public.permissions
for select
to authenticated
using (true);

create policy "authenticated users read role permissions"
on public.role_permissions
for select
to authenticated
using (true);

-- No client-side INSERT, UPDATE or DELETE policies.
-- Permission definitions are controlled centrally.

-- =====================================================
-- END GROUP 6
-- =====================================================


-- =====================================================
-- GROUP 7: BUSINESS APPLICATION READ POLICIES
-- =====================================================

create policy "applicants read own applications"
on public.business_applications
for select
to authenticated
using (
  submitted_by = auth.uid()
  or public.is_platform_admin()
);

-- Application creation and review will use
-- controlled database functions.

-- =====================================================
-- END GROUP 7
-- =====================================================


-- =====================================================
-- GROUP 8: MODULE ACCESS POLICIES
-- =====================================================

-- Authenticated users can view the platform module catalog.
create policy "authenticated users read modules"
on public.modules
for select
to authenticated
using (true);

-- Business members and platform administrators
-- can view business module activation records.
create policy "authorized users read business modules"
on public.business_modules
for select
to authenticated
using (
  public.is_platform_admin()
  or public.is_business_member(business_id)
);

-- Only platform administrators can activate,
-- deactivate, create or delete business module records.
create policy "platform admins create business modules"
on public.business_modules
for insert
to authenticated
with check (
  public.is_platform_admin()
);

create policy "platform admins update business modules"
on public.business_modules
for update
to authenticated
using (
  public.is_platform_admin()
)
with check (
  public.is_platform_admin()
);

create policy "platform admins delete business modules"
on public.business_modules
for delete
to authenticated
using (
  public.is_platform_admin()
);

-- =====================================================
-- END GROUP 8
-- =====================================================


-- =====================================================
-- SECTION 6: EXPLICIT TABLE PERMISSIONS
-- =====================================================

-- Remove direct table access from PUBLIC and anon.
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC, anon;

-- Remove existing direct privileges from authenticated.
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM authenticated;

-- Read access, restricted by the existing RLS policies.
GRANT SELECT ON
  public.businesses,
  public.branches,
  public.user_profiles,
  public.platform_admins,
  public.business_memberships,
  public.branch_memberships,
  public.permissions,
  public.role_permissions,
  public.business_applications,
  public.modules,
  public.business_modules
TO authenticated;

-- Profile creation and updates.
GRANT INSERT, UPDATE ON public.user_profiles TO authenticated;

-- Branch management, restricted by branches.manage permission.
GRANT INSERT, UPDATE, DELETE ON public.branches TO authenticated;

-- Module activation management, restricted to platform admins.
GRANT INSERT, UPDATE, DELETE ON public.business_modules TO authenticated;

-- =====================================================
-- END SECTION 6
-- =====================================================

-- =====================================================
-- SECTION 7: SECURE BUSINESS REGISTRATION
-- =====================================================

create or replace function public.register_business(
  p_name text,
  p_slug text,
  p_business_type public.business_type,
  p_description text default null,
  p_email text default null,
  p_phone text default null,
  p_address text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_user_id uuid := auth.uid();
  v_business_id uuid;
  v_slug text := lower(btrim(coalesce(p_slug, '')));
begin
  if v_user_id is null then
    raise exception 'Authentication required'
      using errcode = '42501';
  end if;

  if p_name is null or btrim(p_name) = '' then
    raise exception 'Business name is required'
      using errcode = '22023';
  end if;

  if p_business_type is null then
    raise exception 'Business type is required'
      using errcode = '22023';
  end if;

  if v_slug !~ '^[a-z0-9]+(-[a-z0-9]+)*$' then
    raise exception 'Invalid business slug'
      using errcode = '22023';
  end if;

  insert into public.businesses (
    name,
    slug,
    business_type,
    description,
    email,
    phone,
    address
  )
  values (
    btrim(p_name),
    v_slug,
    p_business_type,
    coalesce(p_description, ''),
    nullif(btrim(p_email), ''),
    nullif(btrim(p_phone), ''),
    nullif(btrim(p_address), '')
  )
  returning id into v_business_id;

  insert into public.business_memberships (
    business_id,
    user_id,
    role
  )
  values (
    v_business_id,
    v_user_id,
    'owner'
  );

  insert into public.business_applications (
    business_id,
    submitted_by
  )
  values (
    v_business_id,
    v_user_id
  );

  return v_business_id;
end;
$function$;

revoke all on function public.register_business(
  text, text, public.business_type, text, text, text, text
) from public, anon, authenticated;

grant execute on function public.register_business(
  text, text, public.business_type, text, text, text, text
) to authenticated;

-- =====================================================
-- END SECTION 7
-- =====================================================

-- =====================================================
-- SECTION 8: SUPER ADMIN APPLICATION APPROVAL
-- =====================================================

create or replace function public.review_business_application(
  p_application_id uuid,
  p_decision text,
  p_review_notes text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_admin_id uuid := auth.uid();
  v_business_id uuid;
  v_status text;
begin
  if v_admin_id is null or not exists (
    select 1
    from public.platform_admins
    where user_id = v_admin_id
  ) then
    raise exception 'Platform administrator access required'
      using errcode = '42501';
  end if;

  if p_decision not in ('approved', 'rejected') then
    raise exception 'Decision must be approved or rejected'
      using errcode = '22023';
  end if;

  select business_id, application_status
  into v_business_id, v_status
  from public.business_applications
  where id = p_application_id
  for update;

  if not found then
    raise exception 'Application not found';
  end if;

  if v_status <> 'pending' then
    raise exception 'Application has already been reviewed';
  end if;

  update public.business_applications
  set application_status = p_decision,
      reviewed_by = v_admin_id,
      reviewed_at = now(),
      review_notes = p_review_notes
  where id = p_application_id;

  update public.businesses
  set status = p_decision::public.business_status,
      updated_at = now()
  where id = v_business_id;

  return p_application_id;
end;
$function$;

revoke all on function public.review_business_application(
  uuid, text, text
) from public, anon, authenticated;

grant execute on function public.review_business_application(
  uuid, text, text
) to authenticated;

-- =====================================================
-- END SECTION 8
-- =====================================================

-- =====================================================
-- SECTION 10: STAFF INVITATIONS
-- =====================================================

create table public.business_invitations (
  id uuid primary key default gen_random_uuid(),
  business_id uuid not null
    references public.businesses(id) on delete cascade,
  email text not null,
  role public.staff_role not null,
  invited_by uuid not null
    references auth.users(id),
  status text not null default 'pending'
    check (status in (
      'pending', 'accepted', 'revoked', 'expired', 'failed'
    )),
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default (now() + interval '7 days'),
  accepted_by uuid references auth.users(id),
  accepted_at timestamptz
);

create index business_invitations_business_idx
  on public.business_invitations(business_id);

create index business_invitations_email_idx
  on public.business_invitations(lower(email));

create unique index business_invitations_pending_unique
  on public.business_invitations(business_id, lower(email))
  where status = 'pending';

alter table public.business_invitations enable row level security;

create policy "Authorized staff read business invitations"
on public.business_invitations
for select
to authenticated
using (
  public.is_platform_admin()
  or public.has_business_permission(
    business_id, 'staff.manage'
  )
);

revoke all on public.business_invitations
  from public, anon, authenticated;

grant select on public.business_invitations
  to authenticated;

-- Disable direct staff creation; invitations will control onboarding.
  uuid, uuid, public.staff_role
) from public, anon, authenticated;

-- =====================================================
-- END SECTION 10
-- =====================================================

-- =====================================================
-- SECTION 11: CREATE STAFF INVITATIONS SECURELY
-- =====================================================

create or replace function public.create_business_invitation(
  p_business_id uuid,
  p_email text,
  p_role public.staff_role
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_actor_id uuid := auth.uid();
  v_actor_role public.staff_role;
  v_email text := lower(btrim(coalesce(p_email, '')));
  v_invitation_id uuid;
  v_business_status public.business_status;
begin
  if v_actor_id is null then
    raise exception 'Authentication required'
      using errcode = '42501';
  end if;

  select role into v_actor_role
  from public.business_memberships
  where business_id = p_business_id
    and user_id = v_actor_id
    and is_active = true;

  if v_actor_role is null
     or not public.has_business_permission(
       p_business_id, 'staff.manage'
     ) then
    raise exception 'Staff management permission required'
      using errcode = '42501';
  end if;

  select status into v_business_status
  from public.businesses
  where id = p_business_id;

  if v_business_status is distinct from 'approved'::public.business_status then
    raise exception 'Business must be approved before inviting staff';
  end if;

  if v_email !~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$' then
    raise exception 'A valid email address is required'
      using errcode = '22023';
  end if;

  if p_role is null or p_role = 'owner' then
    raise exception 'Owner role cannot be assigned through invitations'
      using errcode = '42501';
  end if;

  if v_actor_role = 'manager'
     and p_role not in (
       'cashier', 'waiter', 'kitchen_staff', 'receptionist'
     ) then
    raise exception 'Managers cannot invite this staff role'
      using errcode = '42501';
  end if;

  insert into public.business_invitations (
    business_id, email, role, invited_by
  )
  values (
    p_business_id, v_email, p_role, v_actor_id
  )
  returning id into v_invitation_id;

  return v_invitation_id;

exception
  when unique_violation then
    raise exception 'A pending invitation already exists for this email';
end;
$function$;

revoke all on function public.create_business_invitation(
  uuid, text, public.staff_role
) from public, anon, authenticated;

grant execute on function public.create_business_invitation(
  uuid, text, public.staff_role
) to authenticated;

-- =====================================================
-- END SECTION 11
-- =====================================================

-- =====================================================
-- SECTION 12: ACCEPT STAFF INVITATIONS
-- =====================================================

create or replace function public.accept_business_invitation(
  p_invitation_id uuid
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_user_id uuid := auth.uid();
  v_user_email text;
  v_business_id uuid;
  v_role public.staff_role;
  v_membership_id uuid;
begin
  if v_user_id is null then
    raise exception 'Authentication required'
      using errcode = '42501';
  end if;

  select lower(email)
  into v_user_email
  from auth.users
  where id = v_user_id;

  if v_user_email is null then
    raise exception 'Authenticated email not found';
  end if;

  select business_id, role
  into v_business_id, v_role
  from public.business_invitations
  where id = p_invitation_id
    and lower(email) = v_user_email
    and status = 'pending'
    and expires_at > now()
  for update;

  if not found then
    raise exception 'Invitation is invalid, expired, or already used';
  end if;

  insert into public.business_memberships (
    business_id, user_id, role
  )
  values (
    v_business_id, v_user_id, v_role
  )
  returning id into v_membership_id;

  update public.business_invitations
  set status = 'accepted',
      accepted_by = v_user_id,
      accepted_at = now()
  where id = p_invitation_id;

  return v_membership_id;
end;
$function$;

revoke all on function public.accept_business_invitation(uuid)
  from public, anon, authenticated;

grant execute on function public.accept_business_invitation(uuid)
  to authenticated;

-- =====================================================
-- END SECTION 12
-- =====================================================
