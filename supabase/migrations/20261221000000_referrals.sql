-- Invite a friend (docs/V1_4_3_PLAN.md §3). Only the referral Edge Function (service role)
-- reads and writes these tables; the app never touches them directly (RLS on, no policies).
create table public.referral_codes (
    code text primary key check (code ~ '^[A-HJKMNP-Z2-9]{6}$'),
    rc_id text not null unique check (char_length(rc_id) <= 200),
    created_at timestamptz not null default now()
);

create table public.referral_claims (
    id bigint generated always as identity primary key,
    code text not null references public.referral_codes (code),
    friend_rc_id text not null unique check (char_length(friend_rc_id) <= 200),
    friend_device text not null unique check (char_length(friend_device) = 64),
    platform text not null check (platform in ('ios', 'android')),
    -- 'granted' when both got their week, 'pending' while a RevenueCat call still has to succeed.
    inviter_status text not null default 'pending' check (inviter_status in ('pending', 'granted', 'capped')),
    friend_status text not null default 'pending' check (friend_status in ('pending', 'granted')),
    created_at timestamptz not null default now()
);

create index referral_claims_code_idx on public.referral_claims (code);

alter table public.referral_codes enable row level security;
alter table public.referral_claims enable row level security;
