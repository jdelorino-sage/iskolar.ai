from enum import Enum
from dataclasses import dataclass


class ModelTier(Enum):
    HAIKU = "claude-haiku-4-5-20251001"       # Tier 1: Fast, cheap
    SONNET = "claude-sonnet-4-5-20250929"      # Tier 2: Balanced
    OPUS = "claude-opus-4-6"                   # Tier 3: Maximum intelligence


class PromptCategory(Enum):
    GREETING = "greeting"                      # "Hi", "Hello" → No AI needed
    SIMPLE_QA = "simple_qa"                    # "What is 2+2?" → Haiku
    DEFINITION = "definition"                  # "Define photosynthesis" → Haiku
    EXPLANATION = "explanation"                 # "Explain Newton's 3rd law" → Haiku/Sonnet
    PROBLEM_SOLVING = "problem_solving"        # "Solve this equation..." → Sonnet
    ESSAY_REVIEW = "essay_review"              # "Review my essay..." → Sonnet
    COMPLEX_ANALYSIS = "complex_analysis"      # "Compare and contrast..." → Sonnet/Opus
    PROJECT_PLANNING = "project_planning"      # "Help me plan my thesis..." → Opus
    CREATIVE_WRITING = "creative_writing"      # "Write a story about..." → Sonnet
    CODE_HELP = "code_help"                    # "Debug this code..." → Sonnet
    MULTI_STEP_REASONING = "multi_step"        # Multi-part problems → Opus
    CURRICULUM_DEEP_DIVE = "curriculum_deep"   # Deep subject mastery → Opus


@dataclass
class ComplexityScore:
    token_estimate: int          # Estimated input + output tokens
    reasoning_depth: int         # 1-10 scale
    subject_specificity: int     # 1-10 (generic → highly specialized)
    context_window_need: int     # 1-10 (how much context needed)
    safety_sensitivity: int      # 1-10 (child safety concern level)
    category: PromptCategory

    @property
    def total_score(self) -> float:
        return (
            self.reasoning_depth * 0.35
            + self.subject_specificity * 0.20
            + self.context_window_need * 0.20
            + self.safety_sensitivity * 0.15
            + min(self.token_estimate / 1000, 10) * 0.10
        )

    @property
    def recommended_tier(self) -> ModelTier:
        score = self.total_score
        if score <= 3.0:
            return ModelTier.HAIKU
        elif score <= 6.5:
            return ModelTier.SONNET
        else:
            return ModelTier.OPUS


class PromptClassifier:
    """
    Classifies incoming prompts to determine optimal Claude model.
    Uses a lightweight rule-based system + optional Haiku pre-classification.
    """

    # Keywords that indicate simple queries (→ Haiku)
    SIMPLE_INDICATORS = [
        "define",
        "what is",
        "ano ang",
        "meaning of",
        "translate",
        "spell",
        "when was",
        "who is",
        "true or false",
        "yes or no",
        "list",
    ]

    # Keywords that indicate complex queries (→ Sonnet/Opus)
    COMPLEX_INDICATORS = [
        "explain why",
        "compare and contrast",
        "analyze",
        "evaluate",
        "create a plan",
        "write an essay",
        "solve step by step",
        "debug",
        "review my",
        "design",
        "ipaliwanag",
        "suriin",
        "help me understand",
        "what would happen if",
    ]

    # Keywords that indicate maximum complexity (→ Opus)
    OPUS_INDICATORS = [
        "thesis",
        "research paper",
        "full project plan",
        "comprehensive analysis",
        "multi-part",
        "long-form",
        "detailed curriculum",
    ]

    def classify(self, prompt: str, context: dict | None = None) -> ComplexityScore:
        prompt_lower = prompt.lower().strip()
        word_count = len(prompt_lower.split())

        # Rule 1: Greetings — don't even call AI
        if word_count <= 5 and any(
            g in prompt_lower
            for g in ["hi", "hello", "kumusta", "hey", "good morning", "magandang"]
        ):
            return ComplexityScore(
                token_estimate=50,
                reasoning_depth=1,
                subject_specificity=1,
                context_window_need=1,
                safety_sensitivity=1,
                category=PromptCategory.GREETING,
            )

        # Rule 2: Simple Q&A / Definitions
        if any(ind in prompt_lower for ind in self.SIMPLE_INDICATORS) and word_count < 30:
            return ComplexityScore(
                token_estimate=200,
                reasoning_depth=2,
                subject_specificity=3,
                context_window_need=2,
                safety_sensitivity=2,
                category=PromptCategory.SIMPLE_QA,
            )

        # Rule 3: Opus-tier indicators
        if any(ind in prompt_lower for ind in self.OPUS_INDICATORS):
            return ComplexityScore(
                token_estimate=2000,
                reasoning_depth=9,
                subject_specificity=8,
                context_window_need=8,
                safety_sensitivity=3,
                category=PromptCategory.MULTI_STEP_REASONING,
            )

        # Rule 4: Complex indicators → Sonnet
        if any(ind in prompt_lower for ind in self.COMPLEX_INDICATORS):
            return ComplexityScore(
                token_estimate=1000,
                reasoning_depth=6,
                subject_specificity=6,
                context_window_need=5,
                safety_sensitivity=3,
                category=PromptCategory.PROBLEM_SOLVING,
            )

        # Rule 5: Long prompts with file attachments → Sonnet+
        if word_count > 100 or (context and context.get("has_files")):
            return ComplexityScore(
                token_estimate=1500,
                reasoning_depth=7,
                subject_specificity=5,
                context_window_need=7,
                safety_sensitivity=3,
                category=PromptCategory.COMPLEX_ANALYSIS,
            )

        # Default: Medium complexity → Haiku (cost-efficient default)
        return ComplexityScore(
            token_estimate=400,
            reasoning_depth=4,
            subject_specificity=4,
            context_window_need=3,
            safety_sensitivity=2,
            category=PromptCategory.EXPLANATION,
        )
