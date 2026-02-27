from typing import Any, Optional


class UsageTracker:
    """
    Tracks per-user AI usage for quota enforcement and cost analytics.
    Connects to PostgreSQL (usage_events) and Redis (rate limiting).

    Phase 1: Stub implementation that always allows requests.
    """

    async def check_quota(self, user_id: str) -> dict[str, Any]:
        # TODO: Implement quota checking:
        # 1. Check user's subscription tier (free: 20/day, basic: 100/day, premium: unlimited)
        # 2. Count today's queries from Redis counter
        # 3. Return allowed/denied with remaining quota
        return {"allowed": True, "remaining": 999, "tier": "premium"}

    async def log(
        self,
        user_id: str,
        tokens: int = 0,
        input_tokens: int = 0,
        output_tokens: int = 0,
        model: str = "",
        category: str = "",
        complexity_score: float = 0.0,
        elapsed_ms: float = 0.0,
        cached: bool = False,
        **kwargs: Optional[Any],
    ) -> None:
        # TODO: Implement usage logging:
        # 1. Insert into usage_events (TimescaleDB)
        # 2. Increment Redis daily counter
        # 3. Calculate and store cost_usd
        pass
