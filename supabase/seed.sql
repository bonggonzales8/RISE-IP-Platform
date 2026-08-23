-- Sample/dummy data only — no real IPO records go in until NCIP's DPO clears it.

insert into public.domains
  (domain_id, ipo_name, organization_type, ancestral_domain_name, region, province, ethnolinguistic_group, multi_community_flag, moa_signed, completion_status, facilitating_office)
values
  ('AD-001', 'Kalinga Weavers Cooperative', 'cooperative', 'Kalinga Ancestral Domain', 'CAR', 'Kalinga', 'Kalinga', false, true, 'digital', 'NCIP-CAR'),
  ('AD-002', 'Ifugao Rice Terraces Farmers Association', 'association', 'Ifugao Ancestral Domain', 'CAR', 'Ifugao', 'Ifugao', true, false, 'digital', 'NCIP-CAR'),
  ('AD-003', 'Higaonon Multi-Purpose Cooperative', 'cooperative', 'Higaonon Ancestral Domain', 'Region X', 'Bukidnon', 'Higaonon', true, false, 'digital', 'NCIP-X'),
  ('AD-004', 'Manobo Agroforestry Association', 'association', 'Manobo Ancestral Domain', 'Region XI', 'Davao del Sur', 'Manobo', false, false, 'paper_pending', 'NCIP-XI'),
  ('AD-005', 'Teduray Handicrafts Cooperative', 'cooperative', 'Teduray Ancestral Domain', 'BARMM', 'Maguindanao', 'Teduray', true, true, 'digital', 'NCIP-BARMM'),
  ('AD-006', 'Aeta Community Enterprise Group', 'other', 'Aeta Ancestral Domain', 'Region III', 'Zambales', 'Aeta', false, false, 'not_reached', 'NCIP-III'),
  ('AD-007', 'Bagobo-Tagabawa Growers Association', 'association', 'Bagobo-Tagabawa Ancestral Domain', 'Region XI', 'Davao City', 'Bagobo-Tagabawa', true, false, 'digital', 'NCIP-XI'),
  ('AD-008', 'Subanen Coastal Producers Cooperative', 'cooperative', 'Subanen Ancestral Domain', 'Region IX', 'Zamboanga del Norte', 'Subanen', false, true, 'digital', 'NCIP-IX'),
  ('AD-009', 'Tboli Weaving Association', 'association', 'Tboli Ancestral Domain', 'Region XII', 'South Cotabato', 'Tboli', true, false, 'paper_pending', 'NCIP-XII'),
  ('AD-010', 'Aytas ng Zambales Livelihood Group', 'other', 'Ayta Ancestral Domain', 'Region III', 'Zambales', 'Ayta', false, false, 'digital', 'NCIP-III')
on conflict (domain_id) do nothing;

-- Track A scored: 7 of the 10 domains
insert into public.track_a_scores (domain_id, c1_revenue_project, c2_fpic_status, c3_signed_moa)
values
  ('AD-001', 4, 5, 5),
  ('AD-002', 5, 4, 3),
  ('AD-003', 3, 5, 2),
  ('AD-005', 5, 5, 5),
  ('AD-007', 2, 3, 2),
  ('AD-008', 4, 4, 5),
  ('AD-009', 1, 2, 1)
on conflict (domain_id) do nothing;

-- Track B assessed: multi-community domains, regardless of eligibility outcome
insert into public.track_b_eligibility (domain_id, constituent_community_count, fragmentation_risk_notes, reserved_slot)
values
  ('AD-002', 3, 'Shared irrigation income stream; no prior split history.', true),
  ('AD-003', 4, 'Two sub-groups with distinct dialects; moderate fragmentation risk noted in FGD.', false),
  ('AD-005', 2, 'MOA already signed with processing partner; not eligible despite multi-community status.', false),
  ('AD-007', 5, 'Five constituent communities, single cacao value chain; low fragmentation risk.', true),
  ('AD-009', 3, 'Weaving guild spans three barangays; prior informal split attempt noted.', false)
on conflict (domain_id) do nothing;
