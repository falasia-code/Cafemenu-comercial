# CafeMenu Commercial MVP v1.0

This is a commercial-platform starter project, not a deployed live service. It includes a Next.js application, Supabase authentication, multi-café data model, owner dashboard, public menu pages, image uploads, and editable theme settings.

## Included
- Owner email/password sign-in and account creation
- Café profile fields: name, public slug, description, address, phone, hours, logo
- Product management: add, price, category, description, photo, hide/show, delete
- Category listing and creation
- Editable menu theme: primary/accent/background colours, font, layout preference, quick palettes
- Public menu route: `/menu/[slug]`
- Supabase Postgres schema and Row Level Security policies
- Supabase Storage bucket and image access policies

## What is not included yet
- Deployed hosting or configured Supabase project
- Actual QR image generation / printable table QR cards
- Subscription billing and payment collection
- Platform super-admin console / tenant onboarding workflow
- Product editing (currently add, hide/show, delete; extend to edit existing product details)
- Order taking (intentionally postponed until phase B)
- Production audit logs, backups, monitoring, email delivery configuration and legal/privacy pages

## Setup (requires a computer for the easiest path)
1. Create a Supabase project at https://supabase.com.
2. In Supabase SQL Editor, run `supabase/schema.sql`.
3. In Supabase Authentication settings, enable email/password sign-in. For testing, configure email confirmation as appropriate; for production, use verified email delivery.
4. Create the first owner account through the app sign-up screen.
5. In Supabase Authentication > Users, copy the owner's UUID.
6. In SQL Editor create a café and membership:
   ```sql
   insert into public.cafes (name, slug, description, address)
   values ('Demo Cafe', 'demo-cafe', 'A welcoming café', 'Addis Ababa')
   returning id;
   ```
   Use the returned café UUID and auth user UUID:
   ```sql
   insert into public.cafe_members (cafe_id, user_id, role)
   values ('CAFE_UUID', 'AUTH_USER_UUID', 'owner');
   ```
7. Copy the Supabase Project URL and anon/public key into `.env.local` using `.env.example`.
8. Install Node.js, then run:
   ```bash
   npm install
   npm run dev
   ```
9. Deploy to Vercel and set the same environment variables there. Connect the GitHub repository if desired.

## Security notes
- Do not put a Supabase service-role key in browser code or commit it.
- The SQL policies use membership checks to isolate cafés. Review policies with a security professional before taking real customer/business data.
- Public menu reads expose only published café details and available products by policy.
- Public image bucket means anyone with an image URL can view menu images; do not upload private material.
- Restrict production signup and implement an admin-controlled café onboarding flow before commercial launch.

## Next recommended engineering steps
1. Add platform super-admin role and café onboarding/invitation flow.
2. Add product edit form and image replacement/deletion.
3. Generate actual QR codes for canonical public URLs.
4. Add subscription plans, billing provider integration and account suspension rules.
5. Add custom domain support, multilingual content and analytics.
