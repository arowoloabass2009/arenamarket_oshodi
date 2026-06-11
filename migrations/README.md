# Arena Market Oshodi — Database Migrations

## Setup Order

Run the SQL files in this order in your **Supabase SQL Editor**:

1. `001_initial_schema.sql` — Creates all tables, triggers and functions
2. `002_rls_policies.sql` — Enables Row Level Security and adds access policies
3. `003_storage.sql` — Creates storage buckets for KYC docs, product images and avatars

## After Running Migrations

Update `js/supabase.js` with your actual Supabase credentials:

```js
const SUPABASE_URL = 'https://YOUR_PROJECT_ID.supabase.co';
const SUPABASE_KEY = 'YOUR_ANON_KEY';
```

Also update the Paystack public key in `js/supabase.js`:

```js
key: 'pk_test_YOUR_PAYSTACK_PUBLIC_KEY',
```

## Tables Created

| Table | Description |
|-------|-------------|
| `profiles` | User accounts and roles |
| `kyc_records` | Identity verification records |
| `products` | Product listings across all 8 sections |
| `orders` | Purchase orders with delivery/pickup info |
| `wishlists` | User saved items |
| `contact_messages` | Contact form submissions |
| `reviews` | Product and seller reviews |
| `payments` | Payment transactions with escrow tracking |

## Market Sections

Products are categorised under these sections:
- `shoes` — Footwear
- `clothes` — Fashion and textiles
- `electronics` — Gadgets and appliances
- `vegetables` — Fresh produce and peppers
- `fruits` — Fresh fruits
- `abateur` — Meat and poultry
- `kids` — Children's materials
- `others` — General necessities
