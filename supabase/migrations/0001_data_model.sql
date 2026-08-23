-- RISE-IP data model per Build Brief §2.
-- Track A and Track B are two independent, separately-scored processes over
-- overlapping-but-distinct sets of domains. Do not collapse into one `track` enum.

create extension if not exists "pgcrypto";

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- === domains ==================================================================

create table public.domains (
  domain_id text primary key,
  ipo_name text not null,
  organization_type text not null check (organization_type in ('association', 'cooperative', 'other')),
  ancestral_domain_name text,
  region text,
  province text,
  ethnolinguistic_group text,
  multi_community_flag boolean not null default false,
  moa_signed boolean not null default false,
  completion_status text not null default 'not_reached'
    check (completion_status in ('digital', 'paper_pending', 'not_reached')),
  facilitating_office text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create trigger domains_set_updated_at
  before update on public.domains
  for each row execute function public.set_updated_at();

-- === scoring_config ============================================================
-- Track A weights are OSESSC-editable configuration, not hardcoded in the formula.
-- Single active row (id = 1) is the current weighting.

create table public.scoring_config (
  id integer primary key default 1,
  c1_weight numeric not null default 0.5,
  c2_weight numeric not null default 0.3,
  c3_weight numeric not null default 0.2,
  updated_at timestamptz not null default now(),
  constraint scoring_config_single_row check (id = 1)
);

create trigger scoring_config_set_updated_at
  before update on public.scoring_config
  for each row execute function public.set_updated_at();

insert into public.scoring_config (id) values (1);

-- === track_a_scores ============================================================
-- One row per domain scored for Track A. weighted_score/rank/shortlisted are
-- derived (see track_a_scores_view below) rather than stored, so they always
-- reflect the current scoring_config and the current set of scored domains.

create table public.track_a_scores (
  domain_id text primary key references public.domains (domain_id) on delete cascade,
  c1_revenue_project integer not null check (c1_revenue_project between 0 and 5),
  c2_fpic_status integer not null check (c2_fpic_status between 0 and 5),
  c3_signed_moa integer not null check (c3_signed_moa between 0 and 5),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create trigger track_a_scores_set_updated_at
  before update on public.track_a_scores
  for each row execute function public.set_updated_at();

create view public.track_a_scores_view
  with (security_invoker = true) as
select
  ts.domain_id,
  ts.c1_revenue_project,
  ts.c2_fpic_status,
  ts.c3_signed_moa,
  ts.created_at,
  ts.updated_at,
  (ts.c1_revenue_project * cfg.c1_weight
    + ts.c2_fpic_status * cfg.c2_weight
    + ts.c3_signed_moa * cfg.c3_weight) as weighted_score,
  rank() over (
    order by
      (ts.c1_revenue_project * cfg.c1_weight
        + ts.c2_fpic_status * cfg.c2_weight
        + ts.c3_signed_moa * cfg.c3_weight) desc
  ) as rank,
  (rank() over (
    order by
      (ts.c1_revenue_project * cfg.c1_weight
        + ts.c2_fpic_status * cfg.c2_weight
        + ts.c3_signed_moa * cfg.c3_weight) desc
  ) <= 40) as shortlisted
from public.track_a_scores ts
cross join public.scoring_config cfg;

-- === track_b_eligibility =======================================================
-- One row per domain assessed for Track B. `eligible` is derived from domains'
-- multi_community_flag/moa_signed, not stored, so it never drifts out of sync.

create table public.track_b_eligibility (
  domain_id text primary key references public.domains (domain_id) on delete cascade,
  constituent_community_count integer,
  fragmentation_risk_notes text,
  reserved_slot boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create trigger track_b_eligibility_set_updated_at
  before update on public.track_b_eligibility
  for each row execute function public.set_updated_at();

create view public.track_b_eligibility_view
  with (security_invoker = true) as
select
  tb.domain_id,
  tb.constituent_community_count,
  tb.fragmentation_risk_notes,
  tb.reserved_slot,
  tb.created_at,
  tb.updated_at,
  (d.multi_community_flag and not d.moa_signed) as eligible
from public.track_b_eligibility tb
join public.domains d on d.domain_id = tb.domain_id;

-- === RLS ========================================================================
-- Stage 2 MVP is read-only for signed-in users; writes come from the Kobo
-- webhook (service_role, which bypasses RLS) or later admin tooling.

alter table public.domains enable row level security;
alter table public.scoring_config enable row level security;
alter table public.track_a_scores enable row level security;
alter table public.track_b_eligibility enable row level security;

create policy "authenticated can read domains"
  on public.domains for select
  to authenticated
  using (true);

create policy "authenticated can read scoring_config"
  on public.scoring_config for select
  to authenticated
  using (true);

create policy "authenticated can read track_a_scores"
  on public.track_a_scores for select
  to authenticated
  using (true);

create policy "authenticated can read track_b_eligibility"
  on public.track_b_eligibility for select
  to authenticated
  using (true);

grant select on public.track_a_scores_view to authenticated;
grant select on public.track_b_eligibility_view to authenticated;
