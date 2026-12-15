# Next.js 15 + Supabase Atomic AI Credits Ledger (MIT)

Never ship an AI SaaS without an **atomic, race-condition-proof credit cap** in PostgreSQL.

Naive `SELECT balance` -> `call OpenAI/Claude` -> `UPDATE balance` flows let parallel requests bypass user quotas and burn your API key in seconds.

## What's Included

- `001_atomic_credits.sql` — Single-statement row-locked `consume_ai_credits()` PostgreSQL RPC with `CHECK (balance_credits >= 0)` + `idempotency_key` so retried webhooks/requests never double-charge.
- `credits.ts` — Drop-in TypeScript wrapper for Next.js 15 App Router API routes.

## Full Production Boilerplate & 32 Builder Toolkits

Want the complete Next.js 15 + Tailwind v4 + Supabase Multi-Org RBAC + Stripe Webhook + EU Legal starter kit?
- **SupaLaunch AI SaaS Boilerplate (€69 / €149):** https://supalaunch.dynonode.com/ai-saas-boilerplate.html
- **32 Builder Toolkits & n8n Workflows:** https://supalaunch.dynonode.com/toolkits.html

## License

MIT — Toxic Dreams Engineering (KvK 74716344, Netherlands).
