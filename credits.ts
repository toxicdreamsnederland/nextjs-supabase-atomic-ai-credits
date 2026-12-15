/**
 * TypeScript Helper for Atomic AI Credit Consumption in Next.js 15 Route Handlers (MIT)
 * Full Multi-Org SaaS Starter Kit: https://supalaunch.dynonode.com/ai-saas-boilerplate.html
 */
export interface CreditCheckResult {
  allowed: boolean;
  remaining_credits: number;
  already_processed: boolean;
}

export async function consumeOrgCredits(
  supabaseAdmin: { rpc: (fn: string, params: Record<string, unknown>) => Promise<{ data: CreditCheckResult[] | null; error: { message: string } | null }> },
  orgId: string,
  cost: number,
  idempotencyKey: string,
  reason = 'llm_generation'
): Promise<CreditCheckResult> {
  const { data, error } = await supabaseAdmin.rpc('consume_ai_credits', {
    p_org_id: orgId,
    p_cost: cost,
    p_idempotency_key: idempotencyKey,
    p_reason: reason,
    p_meta: { ts: new Date().toISOString() }
  });
  if (error) throw new Error(`Credit ledger RPC error: ${error.message}`);
  const row = data?.[0];
  if (!row) return { allowed: false, remaining_credits: 0, already_processed: false };
  return row;
}
