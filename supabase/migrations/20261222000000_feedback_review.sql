-- Feedback triage: mark a report as looked at so it is not reviewed again.
-- reviewed_at null = not looked at yet. review_note = what was done (fixed, no change and why).
alter table public.feedback
    add column reviewed_at timestamptz,
    add column review_note text check (char_length(review_note) <= 300);

create index feedback_unreviewed_idx on public.feedback (created_at) where reviewed_at is null;
