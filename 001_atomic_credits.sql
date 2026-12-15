-- Atomic AI Credit Cap Ledger for PostgreSQL / Supabase (MIT)
-- Prevents concurrent request race conditions from draining your LLM API budget.
-- Full Next.js 15 + Supabase Multi-Org RBAC + Stripe Boilerplate: https://supalaunch.dynonode.com/ai-saas-boilerplate.html

CREATE TABLE IF NOT EXISTS public.ai_credit_wallets (
  org_id UUID PRIMARY KEY,
  balance_credits INTEGER NOT NULL DEFAULT 0 CHECK (balance_credits >= 0),
  monthly_cap_credits INTEGER NOT NULL DEFAULT 1000,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.ai_credit_ledger (
  id BIGSERIAL PRIMARY KEY,
  org_id UUID NOT NULL REFERENCES public.ai_credit_wallets(org_id) ON DELETE CASCADE,
  idempotency_key TEXT NOT NULL UNIQUE,
  delta_credits INTEGER NOT NULL,
  reason TEXT NOT NULL,
  metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Atomic single-statement deduction with idempotency protection
CREATE OR REPLACE FUNCTION public.consume_ai_credits(
  p_org_id UUID,
  p_cost INTEGER,
  p_idempotency_key TEXT,
  p_reason TEXT DEFAULT 'llm_call',
  p_meta JSONB DEFAULT '{}'::jsonb
)
RETURNS TABLE(allowed BOOLEAN, remaining_credits INTEGER, already_processed BOOLEAN)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_existing INTEGER;
  v_remaining INTEGER;
BEGIN
  IF p_cost <= 0 THEN
    RAISE EXCEPTION 'p_cost must be > 0';
  END IF;

  -- Idempotency check (safe retries without double-charging)
  SELECT w.balance_credits INTO v_existing
  FROM public.ai_credit_ledger l
  JOIN public.ai_credit_wallets w ON w.org_id = l.org_id
  WHERE l.idempotency_key = p_idempotency_key
  LIMIT 1;

  IF FOUND THEN
    RETURN QUERY SELECT TRUE, v_existing, TRUE;
    RETURN;
  END IF;

  -- Atomic row lock + balance guard
  UPDATE public.ai_credit_wallets
  SET balance_credits = balance_credits - p_cost,
      updated_at = NOW()
  WHERE org_id = p_org_id
    AND balance_credits >= p_cost
  RETURNING balance_credits INTO v_remaining;

  IF NOT FOUND THEN
    SELECT coalesce(balance_credits, 0) INTO v_remaining
    FROM public.ai_credit_wallets WHERE org_id = p_org_id;
    RETURN QUERY SELECT FALSE, coalesce(v_remaining, 0), FALSE;
    RETURN;
  END IF;

  INSERT INTO public.ai_credit_ledger (org_id, idempotency_key, delta_credits, reason, metadata)
  VALUES (p_org_id, p_idempotency_key, -p_cost, p_reason, coalesce(p_meta, '{}'::jsonb));

  RETURN QUERY SELECT TRUE, v_remaining, FALSE;
END;
$$;
