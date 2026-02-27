import anthropic
import hashlib
import json
from datetime import datetime
from typing import Optional

from redis import asyncio as aioredis

from .classifier import PromptClassifier, ModelTier
from .rag import CurriculumRAG
from .templates import PromptTemplateEngine
from .usage import UsageTracker
from .safety import ContentSafetyFilter


class AIOrchestrator:
    """
    Central AI routing service. Receives prompts, classifies complexity,
    retrieves relevant curriculum context, selects optimal Claude model,
    and returns filtered responses.
    """

    def __init__(self) -> None:
        self.client = anthropic.AsyncAnthropic()  # Uses ANTHROPIC_API_KEY env var
        self.classifier = PromptClassifier()
        self.rag = CurriculumRAG()
        self.templates = PromptTemplateEngine()
        self.usage = UsageTracker()
        self.safety = ContentSafetyFilter()
        self.redis: Optional[aioredis.Redis] = None  # type: ignore[type-arg]

    async def init_redis(self, redis_url: str) -> None:
        self.redis = aioredis.from_url(redis_url)

    async def process(
        self,
        user_id: str,
        prompt: str,
        subject: Optional[str] = None,
        grade_level: Optional[int] = None,
        project_id: Optional[str] = None,
        conversation_history: Optional[list[dict[str, str]]] = None,
        files: Optional[list[str]] = None,
    ) -> dict:
        """Main entry point for all AI requests."""

        start_time = datetime.utcnow()

        # Step 1: Check user's remaining budget/quota
        quota = await self.usage.check_quota(user_id)
        if not quota["allowed"]:
            return {
                "error": "quota_exceeded",
                "message": (
                    "Naubos na ang iyong Iskolar AI credits para sa araw na ito. "
                    "Mag-upgrade para sa unlimited access."
                ),
                "upgrade_url": "/pricing",
            }

        # Step 2: Classify prompt complexity
        context = {
            "has_files": bool(files),
            "subject": subject,
            "grade_level": grade_level,
            "history_length": len(conversation_history or []),
        }
        complexity = self.classifier.classify(prompt, context)

        # Step 3: Handle greetings without AI call (save tokens)
        if complexity.category.value == "greeting":
            return {
                "response": self._get_greeting_response(grade_level),
                "model_used": "none",
                "tokens_used": 0,
                "cached": False,
            }

        # Step 4: Check response cache
        cache_key = self._build_cache_key(prompt, subject, grade_level)
        cached = await self._get_cached_response(cache_key)
        if cached:
            await self.usage.log(user_id, tokens=0, model="cache", cached=True)
            return {**cached, "cached": True}

        # Step 5: RAG — Retrieve relevant curriculum content
        rag_context = ""
        if subject and grade_level:
            rag_context = await self.rag.retrieve(
                query=prompt,
                subject=subject,
                grade_level=grade_level,
                top_k=5,
            )

        # Step 6: Build system prompt from templates
        system_prompt = self.templates.build(
            subject=subject,
            grade_level=grade_level,
            rag_context=rag_context,
            project_id=project_id,
        )

        # Step 7: Build messages array
        messages: list[dict[str, str]] = []
        if conversation_history:
            # Only keep last 10 turns to control context window
            messages = conversation_history[-20:]  # 10 pairs of user/assistant
        messages.append({"role": "user", "content": prompt})

        # Step 8: Select model tier
        model = complexity.recommended_tier.value

        # Step 9: Adjust max_tokens based on complexity
        max_tokens_map = {
            ModelTier.HAIKU: 1024,
            ModelTier.SONNET: 2048,
            ModelTier.OPUS: 4096,
        }
        max_tokens = max_tokens_map[complexity.recommended_tier]

        # Step 10: Call Claude API
        input_tokens = 0
        output_tokens = 0
        try:
            response = await self.client.messages.create(
                model=model,
                max_tokens=max_tokens,
                system=system_prompt,
                messages=messages,
            )

            response_text = response.content[0].text  # type: ignore[union-attr]
            input_tokens = response.usage.input_tokens
            output_tokens = response.usage.output_tokens
            total_tokens = input_tokens + output_tokens

        except anthropic.RateLimitError:
            # Fallback: retry with lower tier
            fallback_model = ModelTier.HAIKU.value
            response = await self.client.messages.create(
                model=fallback_model,
                max_tokens=1024,
                system=system_prompt,
                messages=messages,
            )
            response_text = response.content[0].text  # type: ignore[union-attr]
            input_tokens = response.usage.input_tokens
            output_tokens = response.usage.output_tokens
            total_tokens = input_tokens + output_tokens
            model = fallback_model

        # Step 11: Safety filter (child-safe content)
        filtered_response = await self.safety.filter(response_text, grade_level)

        # Step 12: Cache response for common queries
        if complexity.total_score <= 3.0:
            await self._cache_response(
                cache_key,
                {
                    "response": filtered_response,
                    "model_used": model,
                    "tokens_used": total_tokens,
                },
                ttl=3600,
            )  # Cache simple answers for 1 hour

        # Step 13: Log usage
        elapsed_ms = (datetime.utcnow() - start_time).total_seconds() * 1000
        await self.usage.log(
            user_id=user_id,
            tokens=total_tokens,
            input_tokens=input_tokens,
            output_tokens=output_tokens,
            model=model,
            category=complexity.category.value,
            complexity_score=complexity.total_score,
            elapsed_ms=elapsed_ms,
            cached=False,
        )

        return {
            "response": filtered_response,
            "model_used": model,
            "tokens_used": total_tokens,
            "complexity_score": round(complexity.total_score, 2),
            "category": complexity.category.value,
            "cached": False,
            "elapsed_ms": round(elapsed_ms, 1),
        }

    def _get_greeting_response(self, grade_level: Optional[int] = None) -> str:
        """Return a pre-built greeting without calling AI."""
        if grade_level and grade_level <= 6:
            return (
                "Kumusta, Iskolar! Ako ang AI tutor mo! "
                "Ano ang gusto mong pag-aralan ngayon?"
            )
        return (
            "Kumusta, Iskolar! I'm your AI study buddy. "
            "What subject would you like to work on today?"
        )

    def _build_cache_key(
        self, prompt: str, subject: Optional[str], grade: Optional[int]
    ) -> str:
        raw = f"{prompt.lower().strip()}:{subject}:{grade}"
        return f"ai_cache:{hashlib.sha256(raw.encode()).hexdigest()[:16]}"

    async def _get_cached_response(self, key: str) -> Optional[dict]:
        if not self.redis:
            return None
        data = await self.redis.get(key)
        return json.loads(data) if data else None

    async def _cache_response(self, key: str, data: dict, ttl: int = 3600) -> None:
        if self.redis:
            await self.redis.setex(key, ttl, json.dumps(data))
